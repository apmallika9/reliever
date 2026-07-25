package com.reliever.worker.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.PaymentStatus;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.domain.BusinessType;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.domain.ShiftJobView;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.repository.ShiftJobViewRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.notification.event.WorkerInterestExpressedEvent;
import com.reliever.business.domain.Business;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.dto.WorkerDtos.JobCardResponse;
import com.reliever.worker.dto.WorkerDtos.JobDetailResponse;
import com.reliever.worker.dto.WorkerDtos.LiveAvailabilityResponse;
import com.reliever.worker.dto.WorkerDtos.MyShiftResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.dto.WorkerDtos.RateBusinessRequest;
import com.reliever.worker.dto.WorkerDtos.UpsertProfileRequest;
import com.reliever.worker.dto.WorkerDtos.VerifyOtpRequest;
import com.reliever.worker.repository.WorkerProfileRepository;
import com.reliever.storage.ObjectStorage;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.LocalDate;
import java.time.LocalTime;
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
    private final BusinessRepository businessRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final ShiftJobViewRepository shiftJobViewRepository;
    private final ApplicationEventPublisher eventPublisher;
    private final ObjectStorage objectStorage;

    public WorkerService(
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository,
            ShiftRepository shiftRepository,
            BusinessRepository businessRepository,
            ShiftInterestRepository shiftInterestRepository,
            ShiftJobViewRepository shiftJobViewRepository,
            ApplicationEventPublisher eventPublisher,
            ObjectStorage objectStorage
    ) {
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
        this.shiftRepository = shiftRepository;
        this.businessRepository = businessRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.shiftJobViewRepository = shiftJobViewRepository;
        this.eventPublisher = eventPublisher;
        this.objectStorage = objectStorage;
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
                request.availableUntil(),
                request.vehicle(),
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
            BusinessType category,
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
        Map<UUID, Business> businesses = businessRepository.findAllById(
                openShifts.stream().map(Shift::getBusinessId).distinct().toList()
        ).stream().collect(Collectors.toMap(Business::getId, Function.identity()));

        Set<UUID> interestedShiftIds = shiftInterestRepository
                .findByWorkerIdAndStatusOrderByCreatedAtDesc(current.userId(), InterestStatus.INTERESTED)
                .stream()
                .map(ShiftInterest::getShiftId)
                .collect(Collectors.toSet());

        Set<BusinessType> preferred = ShiftMatchCriteria.decodeCategories(profile.getPreferredCategories());
        int radius = maxDistanceKm != null ? maxDistanceKm : profile.getWorkRadiusKm();

        List<JobCardResponse> cards = new ArrayList<>();
        for (Shift shift : openShifts) {
            Business business = businesses.get(shift.getBusinessId());
            if (business == null) {
                continue;
            }
            if (category != null && business.getBusinessType() != category) {
                continue;
            }
            if (!preferred.isEmpty() && !preferred.contains(business.getBusinessType())) {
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
                    business.getLatitude(),
                    business.getLongitude()
            );
            if (distance != null && distance > radius) {
                continue;
            }

            cards.add(toJobCard(shift, business, distance, interestedShiftIds.contains(shift.getId())));
        }

        cards.sort(Comparator
                .comparing(JobCardResponse::urgent).reversed()
                .thenComparing(c -> c.distanceKm() == null ? Double.MAX_VALUE : c.distanceKm())
                .thenComparing(JobCardResponse::shiftDate)
                .thenComparing(JobCardResponse::startTime));
        return cards;
    }

    @Transactional(readOnly = true)
    public LiveAvailabilityResponse getLiveAvailability() {
        LocalDate today = LocalDate.now();
        LocalTime now = LocalTime.now();

        List<Shift> openShifts = shiftRepository.findByStatusInOrderByCreatedAtDesc(
                EnumSet.of(ShiftStatus.MATCHING, ShiftStatus.POSTED)
        );
        List<Shift> activeOpen = openShifts.stream()
                .filter(shift -> !isShiftStarted(shift, today, now))
                .toList();

        int businessesSearching = (int) activeOpen.stream()
                .map(Shift::getBusinessId)
                .distinct()
                .count();

        int matchingYourSkills = (int) listJobs(null, null, null, null).stream()
                .filter(card -> !isJobCardStarted(card, today, now))
                .count();

        return new LiveAvailabilityResponse(
                businessesSearching,
                matchingYourSkills,
                estimateNextJobMinutes(businessesSearching, matchingYourSkills)
        );
    }

    private static boolean isShiftStarted(Shift shift, LocalDate today, LocalTime now) {
        if (shift.getShiftDate().isBefore(today)) {
            return true;
        }
        if (shift.getShiftDate().isAfter(today)) {
            return false;
        }
        return shift.getStartTime().isBefore(now);
    }

    private static boolean isJobCardStarted(JobCardResponse card, LocalDate today, LocalTime now) {
        if (card.shiftDate().isBefore(today)) {
            return true;
        }
        if (card.shiftDate().isAfter(today)) {
            return false;
        }
        return card.startTime().isBefore(now);
    }

    private static int estimateNextJobMinutes(int businessesSearching, int matchingYourSkills) {
        if (matchingYourSkills >= 8) {
            return 12;
        }
        if (matchingYourSkills >= 4) {
            return 18;
        }
        if (matchingYourSkills >= 2) {
            return 25;
        }
        if (matchingYourSkills >= 1) {
            return 32;
        }
        if (businessesSearching >= 10) {
            return 28;
        }
        if (businessesSearching >= 5) {
            return 35;
        }
        if (businessesSearching >= 1) {
            return 45;
        }
        return 55;
    }

    @Transactional
    public JobDetailResponse getJob(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = workerProfileRepository.findById(current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first"));

        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        Business business = businessRepository.findById(shift.getBusinessId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));

        boolean interested = shiftInterestRepository
                .findByShiftIdAndWorkerId(shiftId, current.userId())
                .map(i -> i.getStatus() == InterestStatus.INTERESTED)
                .orElse(false);

        Double distance = ShiftMatchCriteria.distanceKm(
                profile.getLatitude(),
                profile.getLongitude(),
                business.getLatitude(),
                business.getLongitude()
        );

        recordJobView(shift, shiftId, current.userId());

        return new JobDetailResponse(
                shift.getId(),
                shift.getRoleTitle(),
                business.getName(),
                business.getBusinessType(),
                business.getAddressLine(),
                business.getLocality(),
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
                business.getLatitude(),
                business.getLongitude()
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
        Map<UUID, Business> assignedBusinesses = loadBusinesses(assigned);
        for (Shift shift : assigned) {
            Business business = assignedBusinesses.get(shift.getBusinessId());
            if (business != null) {
                result.add(toMyShift(shift, business, "ASSIGNED"));
            }
        }

        Set<UUID> assignedIds = assigned.stream().map(Shift::getId).collect(Collectors.toSet());
        List<ShiftInterest> interests = shiftInterestRepository
                .findByWorkerIdAndStatusOrderByCreatedAtDesc(current.userId(), InterestStatus.INTERESTED);
        List<Shift> interestedShifts = shiftRepository.findAllById(
                interests.stream().map(ShiftInterest::getShiftId).filter(id -> !assignedIds.contains(id)).toList()
        );
        Map<UUID, Business> interestedBusinesses = loadBusinesses(interestedShifts);
        for (Shift shift : interestedShifts) {
            Business business = interestedBusinesses.get(shift.getBusinessId());
            if (business != null) {
                result.add(toMyShift(shift, business, "INTERESTED"));
            }
        }

        result.sort(Comparator
                .comparing(MyShiftResponse::shiftDate)
                .thenComparing(MyShiftResponse::startTime)
                .reversed());
        return result;
    }

    @Transactional
    public MyShiftResponse markEnRoute(UUID shiftId) {
        Shift shift = requireAssignedShift(shiftId);
        shift.markEnRoute();
        Business business = businessRepository.findById(shift.getBusinessId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        return toMyShift(shift, business, "ASSIGNED");
    }

    @Transactional
    public MyShiftResponse verifyStartOtp(UUID shiftId, VerifyOtpRequest request) {
        Shift shift = requireAssignedShift(shiftId);
        shift.verifyStartOtp(request.otp());
        Business business = businessRepository.findById(shift.getBusinessId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        return toMyShift(shift, business, "ASSIGNED");
    }

    @Transactional
    public MyShiftResponse verifyEndOtp(UUID shiftId, VerifyOtpRequest request) {
        Shift shift = requireAssignedShift(shiftId);
        shift.verifyEndOtp(request.otp());
        workerProfileRepository.findById(SecurityUtils.requireUser().userId())
                .ifPresent(WorkerProfile::recordCompletedShift);
        Business business = businessRepository.findById(shift.getBusinessId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        return toMyShift(shift, business, "ASSIGNED");
    }

    @Transactional
    public MyShiftResponse rateBusiness(UUID shiftId, RateBusinessRequest request) {
        Shift shift = requireAssignedShift(shiftId);
        shift.rateBusiness(request.stars());
        Business business = businessRepository.findById(shift.getBusinessId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        return toMyShift(shift, business, "ASSIGNED");
    }

    private Shift requireAssignedShift(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());
        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        if (!current.userId().equals(shift.getAssignedWorkerId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "NOT_ASSIGNED", "You are not assigned to this shift");
        }
        return shift;
    }

    private void requireProfile(UUID userId) {
        if (!workerProfileRepository.existsById(userId)) {
            throw new ApiException(HttpStatus.NOT_FOUND, "PROFILE_NOT_FOUND", "Complete onboarding first");
        }
    }

    private Map<UUID, Business> loadBusinesses(List<Shift> shifts) {
        return businessRepository.findAllById(shifts.stream().map(Shift::getBusinessId).distinct().toList())
                .stream()
                .collect(Collectors.toMap(Business::getId, Function.identity()));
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
                profile.getAvailableUntil(),
                profile.getVehicle(),
                profile.getRatingAvg() == null ? 0 : profile.getRatingAvg().doubleValue(),
                profile.getCompletedShifts(),
                profile.getLatitude(),
                profile.getLongitude(),
                profile.getLocationLabel(),
                profile.getWorkRadiusKm(),
                resolveProfilePhotoUrl(profile),
                profile.getAadhaarObjectKey() != null && !profile.getAadhaarObjectKey().isBlank(),
                profile.getAadhaarVerificationStatus().name()
        );
    }

    private String resolveProfilePhotoUrl(WorkerProfile profile) {
        if (profile.getProfilePhotoKey() == null || profile.getProfilePhotoKey().isBlank()) {
            return null;
        }
        if (!objectStorage.isAvailable()) {
            return null;
        }
        try {
            return objectStorage.createDownloadUrl(profile.getProfilePhotoKey(), Duration.ofMinutes(30)).toString();
        } catch (Exception ex) {
            return null;
        }
    }

    private JobCardResponse toJobCard(Shift shift, Business business, Double distanceKm, boolean interested) {
        return new JobCardResponse(
                shift.getId(),
                shift.getRoleTitle(),
                business.getName(),
                business.getBusinessType(),
                business.getLocality(),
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

    private MyShiftResponse toMyShift(Shift shift, Business business, String relation) {
        PaymentStatus payment = shift.getPaymentStatus() == null
                ? PaymentStatus.PENDING
                : shift.getPaymentStatus();
        return new MyShiftResponse(
                shift.getId(),
                shift.getRoleTitle(),
                business.getName(),
                business.getBusinessType(),
                business.getLocality(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.isUrgent(),
                shift.getStatus(),
                relation,
                payment.name(),
                shift.isLateArrival(),
                shift.getBusinessRatingStars(),
                shift.getWorkerRatingStars()
        );
    }

    private void recordJobView(Shift shift, UUID shiftId, UUID workerId) {
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            return;
        }
        if (!shiftJobViewRepository.existsByShiftIdAndWorkerId(shiftId, workerId)) {
            shiftJobViewRepository.save(new ShiftJobView(shiftId, workerId));
        }
    }

    private static String encodeCategories(List<BusinessType> categories) {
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
