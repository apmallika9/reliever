package com.reliever.worker.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.domain.ShopType;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.notification.event.WorkerInterestExpressedEvent;
import com.reliever.shop.domain.Shop;
import com.reliever.shop.repository.ShopRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.dto.WorkerDtos.JobCardResponse;
import com.reliever.worker.dto.WorkerDtos.JobDetailResponse;
import com.reliever.worker.dto.WorkerDtos.MyShiftResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.dto.WorkerDtos.UpsertProfileRequest;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class WorkerService {

    private final WorkerProfileRepository workerProfileRepository;
    private final UserRepository userRepository;
    private final ShiftRepository shiftRepository;
    private final ShopRepository shopRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final ApplicationEventPublisher eventPublisher;

    public WorkerService(
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository,
            ShiftRepository shiftRepository,
            ShopRepository shopRepository,
            ShiftInterestRepository shiftInterestRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
        this.shiftRepository = shiftRepository;
        this.shopRepository = shopRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    public ProfileResponse upsertProfile(UpsertProfileRequest request) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        User user = userRepository.findById(current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));

        user.setFullName(request.fullName().trim());

        WorkerProfile profile = workerProfileRepository.findById(user.getId())
                .orElseGet(() -> new WorkerProfile(user.getId()));

        int radius = request.workRadiusKm() == null ? 5 : request.workRadiusKm();
        profile.updateProfile(
                blankToNull(request.skills()),
                encodeCategories(request.preferredCategories()),
                request.gender(),
                request.availabilityStatus(),
                request.latitude(),
                request.longitude(),
                blankToNull(request.locationLabel()),
                radius
        );
        workerProfileRepository.save(profile);
        return toProfileResponse(user, profile);
    }

    @Transactional(readOnly = true)
    public ProfileResponse getProfile() {
        AuthenticatedUser current = SecurityUtils.requireUser();
        User user = userRepository.findById(current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        WorkerProfile profile = workerProfileRepository.findById(user.getId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first"));
        return toProfileResponse(user, profile);
    }

    @Transactional(readOnly = true)
    public List<JobCardResponse> listJobs(
            ShopType category,
            Integer maxDistanceKm,
            Integer minPay,
            Boolean urgentOnly
    ) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = workerProfileRepository.findById(current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first"));

        List<Shift> openShifts = shiftRepository.findByStatusInOrderByCreatedAtDesc(
                EnumSet.of(ShiftStatus.MATCHING, ShiftStatus.POSTED)
        );
        Map<UUID, Shop> shops = shopRepository.findAllById(
                openShifts.stream().map(Shift::getShopId).distinct().toList()
        ).stream().collect(Collectors.toMap(Shop::getId, Function.identity()));

        Set<UUID> interestedShiftIds = shiftInterestRepository
                .findByWorkerIdAndStatusOrderByCreatedAtDesc(current.userId(), InterestStatus.INTERESTED)
                .stream()
                .map(ShiftInterest::getShiftId)
                .collect(Collectors.toSet());

        Set<ShopType> preferred = ShiftMatchCriteria.decodeCategories(profile.getPreferredCategories());
        int radius = maxDistanceKm != null ? maxDistanceKm : profile.getWorkRadiusKm();

        List<JobCardResponse> cards = new ArrayList<>();
        for (Shift shift : openShifts) {
            Shop shop = shops.get(shift.getShopId());
            if (shop == null) {
                continue;
            }
            if (category != null && shop.getShopType() != category) {
                continue;
            }
            if (!preferred.isEmpty() && !preferred.contains(shop.getShopType())) {
                continue;
            }
            if (!ShiftMatchCriteria.genderAllows(shift.getGenderPreference(), profile.getGender())) {
                continue;
            }
            if (minPay != null && shift.getPayInr() < minPay) {
                continue;
            }
            if (Boolean.TRUE.equals(urgentOnly) && !shift.isUrgent()) {
                continue;
            }

            Double distance = ShiftMatchCriteria.distanceKm(
                    profile.getLatitude(),
                    profile.getLongitude(),
                    shop.getLatitude(),
                    shop.getLongitude()
            );
            if (distance != null && distance > radius) {
                continue;
            }

            cards.add(toJobCard(shift, shop, distance, interestedShiftIds.contains(shift.getId())));
        }

        cards.sort(Comparator
                .comparing(JobCardResponse::urgent).reversed()
                .thenComparing(c -> c.distanceKm() == null ? Double.MAX_VALUE : c.distanceKm())
                .thenComparing(JobCardResponse::shiftDate)
                .thenComparing(JobCardResponse::startTime));
        return cards;
    }

    @Transactional(readOnly = true)
    public JobDetailResponse getJob(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = workerProfileRepository.findById(current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first"));

        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        Shop shop = shopRepository.findById(shift.getShopId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHOP_NOT_FOUND", "Shop not found"));

        boolean interested = shiftInterestRepository
                .findByShiftIdAndWorkerId(shiftId, current.userId())
                .map(i -> i.getStatus() == InterestStatus.INTERESTED)
                .orElse(false);

        Double distance = ShiftMatchCriteria.distanceKm(
                profile.getLatitude(),
                profile.getLongitude(),
                shop.getLatitude(),
                shop.getLongitude()
        );

        return new JobDetailResponse(
                shift.getId(),
                shift.getRoleTitle(),
                shop.getName(),
                shop.getShopType(),
                shop.getAddressLine(),
                shop.getLocality(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.getSkillsRequired(),
                shift.getGenderPreference(),
                shift.isUrgent(),
                shift.getStatus(),
                distance,
                interested,
                shop.getLatitude(),
                shop.getLongitude()
        );
    }

    @Transactional
    public JobDetailResponse expressInterest(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());

        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_CLOSED", "This shift is no longer open");
        }

        Optional<ShiftInterest> existing = shiftInterestRepository.findByShiftIdAndWorkerId(shiftId, current.userId());
        if (existing.isPresent()) {
            ShiftInterest interest = existing.get();
            interest.markInterested();
        } else {
            shiftInterestRepository.save(new ShiftInterest(shiftId, current.userId()));
        }
        eventPublisher.publishEvent(new WorkerInterestExpressedEvent(shiftId, current.userId()));
        return getJob(shiftId);
    }

    @Transactional
    public JobDetailResponse withdrawInterest(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());

        ShiftInterest interest = shiftInterestRepository.findByShiftIdAndWorkerId(shiftId, current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "INTEREST_NOT_FOUND", "No interest found"));
        interest.withdraw();
        return getJob(shiftId);
    }

    @Transactional(readOnly = true)
    public List<MyShiftResponse> listMyShifts() {
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());

        List<MyShiftResponse> result = new ArrayList<>();

        List<Shift> assigned = shiftRepository.findByAssignedWorkerIdOrderByCreatedAtDesc(current.userId());
        Map<UUID, Shop> assignedShops = loadShops(assigned);
        for (Shift shift : assigned) {
            Shop shop = assignedShops.get(shift.getShopId());
            if (shop != null) {
                result.add(toMyShift(shift, shop, "ASSIGNED"));
            }
        }

        Set<UUID> assignedIds = assigned.stream().map(Shift::getId).collect(Collectors.toSet());
        List<ShiftInterest> interests = shiftInterestRepository
                .findByWorkerIdAndStatusOrderByCreatedAtDesc(current.userId(), InterestStatus.INTERESTED);
        List<Shift> interestedShifts = shiftRepository.findAllById(
                interests.stream().map(ShiftInterest::getShiftId).filter(id -> !assignedIds.contains(id)).toList()
        );
        Map<UUID, Shop> interestedShops = loadShops(interestedShifts);
        for (Shift shift : interestedShifts) {
            Shop shop = interestedShops.get(shift.getShopId());
            if (shop != null) {
                result.add(toMyShift(shift, shop, "INTERESTED"));
            }
        }

        result.sort(Comparator
                .comparing(MyShiftResponse::shiftDate)
                .thenComparing(MyShiftResponse::startTime)
                .reversed());
        return result;
    }

    private void requireProfile(UUID userId) {
        if (!workerProfileRepository.existsById(userId)) {
            throw new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first");
        }
    }

    private Map<UUID, Shop> loadShops(List<Shift> shifts) {
        return shopRepository.findAllById(shifts.stream().map(Shift::getShopId).distinct().toList())
                .stream()
                .collect(Collectors.toMap(Shop::getId, Function.identity()));
    }

    private ProfileResponse toProfileResponse(User user, WorkerProfile profile) {
        return new ProfileResponse(
                user.getId(),
                user.getFullName(),
                user.getPhone(),
                profile.getSkills(),
                new ArrayList<>(ShiftMatchCriteria.decodeCategories(profile.getPreferredCategories())),
                profile.getGender(),
                profile.getAvailabilityStatus(),
                profile.getRatingAvg() == null ? 0 : profile.getRatingAvg().doubleValue(),
                profile.getCompletedShifts(),
                profile.getLatitude(),
                profile.getLongitude(),
                profile.getLocationLabel(),
                profile.getWorkRadiusKm()
        );
    }

    private JobCardResponse toJobCard(Shift shift, Shop shop, Double distanceKm, boolean interested) {
        return new JobCardResponse(
                shift.getId(),
                shift.getRoleTitle(),
                shop.getName(),
                shop.getShopType(),
                shop.getLocality(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.getSkillsRequired(),
                shift.getGenderPreference(),
                shift.isUrgent(),
                shift.getStatus(),
                distanceKm,
                interested
        );
    }

    private MyShiftResponse toMyShift(Shift shift, Shop shop, String relation) {
        return new MyShiftResponse(
                shift.getId(),
                shift.getRoleTitle(),
                shop.getName(),
                shop.getShopType(),
                shop.getLocality(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.isUrgent(),
                shift.getStatus(),
                relation
        );
    }

    private static String encodeCategories(List<ShopType> categories) {
        if (categories == null || categories.isEmpty()) {
            return null;
        }
        return categories.stream().map(Enum::name).distinct().collect(Collectors.joining(","));
    }

    private static String blankToNull(String value) {
        if (value == null || value.isBlank()) {
            return null;
        }
        return value.trim();
    }
}
