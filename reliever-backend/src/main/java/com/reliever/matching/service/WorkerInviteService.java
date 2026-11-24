package com.reliever.matching.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.business.domain.Business;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.dto.MatchingInsightsDtos.InviteWorkerRequest;
import com.reliever.matching.dto.MatchingInsightsDtos.InviteWorkerResponse;
import com.reliever.matching.dto.MatchingInsightsDtos.NearbyWorkerResponse;
import com.reliever.matching.dto.MatchingInsightsDtos.NearbyWorkersResponse;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.matching.support.ShiftMatchingEstimator;
import com.reliever.notification.event.WorkerInvitedEvent;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import com.reliever.worker.support.WorkerBadges;
import com.reliever.worker.support.WorkerReliability;
import jakarta.validation.Valid;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class WorkerInviteService {

    public enum NearbySort {
        ETA,
        RRI,
        DISTANCE
    }

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final BusinessRepository businessRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final UserRepository userRepository;
    private final ApplicationEventPublisher eventPublisher;

    public WorkerInviteService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            BusinessRepository businessRepository,
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.businessRepository = businessRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public NearbyWorkersResponse listNearbyWorkers(String sortRaw) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = requireBusiness(owner.userId());
        NearbySort sort = parseSort(sortRaw);

        if (business.getLatitude() == null || business.getLongitude() == null) {
            return new NearbyWorkersResponse(List.of(), sort.name());
        }

        Set<UUID> verifiedIds = userRepository.findAll().stream()
                .filter(User::isVerified)
                .map(User::getId)
                .collect(Collectors.toSet());

        Map<UUID, User> users = userRepository.findAll().stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));

        Map<UUID, UUID> pendingInviteByWorker = pendingInviteShiftIds(business.getId());
        Set<UUID> declinedInviteWorkers = declinedInviteWorkerIds(business.getId(), pendingInviteByWorker.keySet());

        List<NearbyWorkerResponse> workers = new ArrayList<>();
        for (WorkerProfile profile : workerProfileRepository.findAll()) {
            if (!isAvailableNearby(profile, business)) {
                continue;
            }
            Set<com.reliever.common.domain.BusinessType> preferred =
                    ShiftMatchCriteria.decodeCategories(profile.getPreferredCategories());
            boolean isCategoryMatch = business.getBusinessType() != null
                    && preferred.contains(business.getBusinessType());
            boolean isOpenToAny = preferred.isEmpty();
            if (!isOpenToAny && !isCategoryMatch) {
                continue;
            }

            Double distance = ShiftMatchCriteria.distanceKm(
                    profile.getLatitude(),
                    profile.getLongitude(),
                    business.getLatitude(),
                    business.getLongitude()
            );
            if (distance == null) {
                continue;
            }
            Integer eta = ShiftMatchingEstimator.estimateArrivalMinutes(distance, ShiftStatus.ASSIGNED);
            User user = users.get(profile.getUserId());
            double rating = profile.getRatingAvg() == null ? 0 : profile.getRatingAvg().doubleValue();
            int completed = profile.getCompletedShifts();
            boolean verified = verifiedIds.contains(profile.getUserId());
            UUID inviteShiftId = pendingInviteByWorker.get(profile.getUserId());
            boolean inviteDeclined = declinedInviteWorkers.contains(profile.getUserId());
            workers.add(new NearbyWorkerResponse(
                    profile.getUserId(),
                    user != null ? user.getFullName() : "Worker",
                    roleHeadline(profile, business, isCategoryMatch),
                    skillsSummary(profile),
                    distance,
                    eta != null ? eta : 60,
                    rating,
                    completed,
                    WorkerReliability.estimatePercent(rating, completed),
                    verified,
                    isCategoryMatch,
                    isOpenToAny,
                    WorkerBadges.compute(rating, completed, verified),
                    inviteShiftId != null,
                    inviteShiftId,
                    inviteDeclined
            ));
        }

        // Matching workers first, then open-to-any; apply secondary sort within each group.
        Comparator<NearbyWorkerResponse> secondary = switch (sort) {
            case RRI -> Comparator.comparingInt(NearbyWorkerResponse::reliabilityPercent).reversed()
                    .thenComparingDouble(NearbyWorkerResponse::distanceKm);
            case DISTANCE -> Comparator.comparingDouble(NearbyWorkerResponse::distanceKm);
            case ETA -> Comparator.comparingInt(NearbyWorkerResponse::etaMinutes)
                    .thenComparingDouble(NearbyWorkerResponse::distanceKm);
        };
        workers.sort(Comparator
                .comparing((NearbyWorkerResponse w) -> w.categoryMatch() ? 0 : 1)
                .thenComparing(secondary));
        return new NearbyWorkersResponse(workers, sort.name());
    }

    @Transactional
    public InviteWorkerResponse inviteWorker(@Valid InviteWorkerRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = requireBusiness(owner.userId());

        if (request.workerId() == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_REQUIRED", "Worker is required");
        }
        if (request.payInr() < 1) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_PAY", "Hourly pay must be at least 1");
        }
        if (request.shiftDate() == null || request.startTime() == null || request.endTime() == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME", "Shift date and times are required");
        }
        if (!request.endTime().isAfter(request.startTime())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME_RANGE", "End time must be after start time");
        }
        LocalDateTime start = LocalDateTime.of(request.shiftDate(), request.startTime());
        if (!start.isAfter(LocalDateTime.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_START_TIME", "Start time must be after the current time");
        }

        WorkerProfile profile = workerProfileRepository.findById(request.workerId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "WORKER_NOT_FOUND", "Worker not found"));
        if (!isAvailableNearby(profile, business)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_NOT_NEARBY", "Worker is not available nearby");
        }

        User worker = userRepository.findById(request.workerId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "WORKER_NOT_FOUND", "Worker not found"));

        String notes = request.notes() == null ? "" : request.notes().trim();
        String roleTitle = roleHeadline(profile, business, true);
        if (roleTitle.length() > 120) {
            roleTitle = roleTitle.substring(0, 120);
        }

        Shift shift = shiftRepository.save(new Shift(
                business.getId(),
                roleTitle,
                request.shiftDate() != null ? request.shiftDate() : LocalDate.now(),
                request.startTime(),
                request.endTime(),
                request.payInr(),
                notes.isBlank() ? profile.getSkills() : notes,
                GenderPreference.ANY,
                false
        ));

        ShiftInterest existing = shiftInterestRepository
                .findByShiftIdAndWorkerId(shift.getId(), worker.getId())
                .orElse(null);
        if (existing == null) {
            shiftInterestRepository.save(ShiftInterest.businessInvite(shift.getId(), worker.getId()));
        }

        eventPublisher.publishEvent(new WorkerInvitedEvent(shift.getId(), worker.getId()));

        long hours = Math.max(1, java.time.Duration.between(
                LocalDateTime.of(shift.getShiftDate(), shift.getStartTime()),
                LocalDateTime.of(shift.getShiftDate(), shift.getEndTime())
        ).toHours());

        return new InviteWorkerResponse(
                shift.getId(),
                worker.getId(),
                worker.getFullName(),
                business.getName() + " has invited " + worker.getFullName()
                        + " for a " + hours + "-hour shift."
        );
    }

    @Transactional
    public void acceptInvite(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        ShiftInterest interest = shiftInterestRepository.findByShiftIdAndWorkerId(shiftId, current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "INVITE_NOT_FOUND", "Invite not found"));
        if (interest.getStatus() != InterestStatus.INVITED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVITE_NOT_PENDING", "Invite is not pending");
        }

        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_CLOSED", "This shift is no longer open");
        }

        interest.markInterested();
        shift.assignWorker(current.userId());
    }

    @Transactional
    public void declineInvite(UUID shiftId) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        ShiftInterest interest = shiftInterestRepository.findByShiftIdAndWorkerId(shiftId, current.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "INVITE_NOT_FOUND", "Invite not found"));
        if (interest.getStatus() != InterestStatus.INVITED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVITE_NOT_PENDING", "Invite is not pending");
        }
        interest.withdraw();
    }

    @Transactional
    public void cancelInvite(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = requireBusiness(owner.userId());
        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        if (!shift.getBusinessId().equals(business.getId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "SHIFT_FORBIDDEN", "Shift does not belong to this business");
        }
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVITE_NOT_CANCELLABLE", "Invite can no longer be cancelled");
        }

        ShiftInterest interest = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INVITED)
                .stream()
                .filter(ShiftInterest::isBusinessInvited)
                .findFirst()
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "INVITE_NOT_FOUND", "Invite not found"));
        interest.withdraw();
        shift.cancel();
    }

    /**
     * Stop the current nearby invite round: cancel pending invites and clear Declined markers
     * so workers can be requested again.
     */
    @Transactional
    public void cancelEntireRequest() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = requireBusiness(owner.userId());

        List<Shift> shifts = shiftRepository.findByBusinessIdOrderByCreatedAtDesc(business.getId());
        if (shifts.isEmpty()) {
            return;
        }
        List<UUID> shiftIds = shifts.stream().map(Shift::getId).toList();
        List<ShiftInterest> invites =
                shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds);
        if (invites.isEmpty()) {
            return;
        }

        Map<UUID, Shift> byId = shifts.stream()
                .collect(Collectors.toMap(Shift::getId, Function.identity()));

        for (ShiftInterest interest : invites) {
            Shift shift = byId.get(interest.getShiftId());
            if (interest.getStatus() == InterestStatus.INVITED
                    && shift != null
                    && (shift.getStatus() == ShiftStatus.MATCHING || shift.getStatus() == ShiftStatus.POSTED)) {
                interest.withdraw();
                shift.cancel();
            }
            interest.clearFromNearby();
        }
    }

    private Map<UUID, UUID> pendingInviteShiftIds(UUID businessId) {
        List<UUID> openShiftIds = shiftRepository.findByBusinessIdOrderByCreatedAtDesc(businessId).stream()
                .filter(shift -> shift.getStatus() == ShiftStatus.MATCHING
                        || shift.getStatus() == ShiftStatus.POSTED)
                .map(Shift::getId)
                .toList();
        if (openShiftIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, UUID> pending = new HashMap<>();
        for (ShiftInterest interest : shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(openShiftIds)) {
            if (interest.getStatus() == InterestStatus.INVITED) {
                pending.putIfAbsent(interest.getWorkerId(), interest.getShiftId());
            }
        }
        return pending;
    }

    private Set<UUID> declinedInviteWorkerIds(UUID businessId, Set<UUID> pendingWorkerIds) {
        List<UUID> shiftIds = shiftRepository.findByBusinessIdOrderByCreatedAtDesc(businessId).stream()
                .map(Shift::getId)
                .toList();
        if (shiftIds.isEmpty()) {
            return Set.of();
        }
        Set<UUID> declined = new java.util.HashSet<>();
        for (ShiftInterest interest : shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds)) {
            if (interest.getStatus() == InterestStatus.WITHDRAWN
                    && !pendingWorkerIds.contains(interest.getWorkerId())) {
                declined.add(interest.getWorkerId());
            }
        }
        return declined;
    }

    private Business requireBusiness(UUID ownerId) {
        return businessRepository.findFirstByOwnerId(ownerId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
    }

    private static NearbySort parseSort(String sortRaw) {
        if (sortRaw == null || sortRaw.isBlank()) {
            return NearbySort.ETA;
        }
        try {
            return NearbySort.valueOf(sortRaw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ex) {
            return NearbySort.ETA;
        }
    }

    private static String roleHeadline(WorkerProfile profile, Business business, boolean categoryMatch) {
        if (categoryMatch && business.getBusinessType() != null) {
            String label = business.getBusinessType().name().toLowerCase(Locale.ROOT);
            label = label.substring(0, 1).toUpperCase(Locale.ROOT) + label.substring(1);
            return label + " match";
        }
        return "Open to any business";
    }

    private static String skillsSummary(WorkerProfile profile) {
        String skills = profile.getSkills() == null ? "" : profile.getSkills().trim();
        return skills.isBlank() ? "Skills not set" : skills;
    }

    private boolean isAvailableNearby(WorkerProfile worker, Business business) {
        if (worker.getAvailabilityStatus() == null
                || worker.getAvailabilityStatus() == AvailabilityStatus.UNAVAILABLE) {
            return false;
        }
        if (business.getLatitude() == null || business.getLongitude() == null) {
            return false;
        }
        Double distance = ShiftMatchCriteria.distanceKm(
                worker.getLatitude(),
                worker.getLongitude(),
                business.getLatitude(),
                business.getLongitude()
        );
        return distance != null && distance <= worker.getWorkRadiusKm();
    }
}
