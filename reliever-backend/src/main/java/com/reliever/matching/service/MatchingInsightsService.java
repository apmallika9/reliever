package com.reliever.matching.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.dto.MatchingInsightsDtos.MatchingInsightsResponse;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.matching.support.ShiftMatchingEstimator;
import com.reliever.business.domain.Business;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.Comparator;
import java.util.List;
import java.util.Locale;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class MatchingInsightsService {

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final BusinessRepository businessRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final UserRepository userRepository;

    public MatchingInsightsService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            BusinessRepository businessRepository,
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.businessRepository = businessRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public MatchingInsightsResponse getInsights() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = businessRepository.findFirstByOwnerId(owner.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));

        List<Shift> shifts = shiftRepository.findByBusinessIdOrderByCreatedAtDesc(business.getId());
        LocalDateTime now = LocalDateTime.now();
        List<Shift> activeShifts = shifts.stream()
                .filter(shift -> isActiveShift(shift, now))
                .toList();

        List<WorkerProfile> workers = workerProfileRepository.findAll();

        ArrivalInsight arrival = computeArrivalInsight(activeShifts, business, workers);
        MatchInsight match = computeMatchInsight(activeShifts, business, workers);
        ShopVicinityInsight vicinity = computeShopVicinityInsight(business, workers);
        NearbyInviteInsight nearbyInvite = computeNearbyInviteInsight(shifts);

        return new MatchingInsightsResponse(
                arrival.minutes(),
                arrival.roleTitle(),
                arrival.shiftId(),
                match.nearbyCount(),
                match.likelyMatchMinutes(),
                match.roleTitle(),
                match.shiftId(),
                vicinity.verifiedWorkersOnline(),
                vicinity.averageResponseMinutes(),
                vicinity.averageArrivalMinutes(),
                vicinity.categoryWorkersAvailable(),
                vicinity.generalWorkersAvailable(),
                vicinity.businessCategoryLabel(),
                computeShiftCompletionPercent(shifts),
                computeRequestAcceptPercent(shifts),
                nearbyInvite.active(),
                nearbyInvite.pendingCount(),
                nearbyInvite.declinedCount(),
                nearbyInvite.workerName()
        );
    }

    private NearbyInviteInsight computeNearbyInviteInsight(List<Shift> shifts) {
        if (shifts.isEmpty()) {
            return NearbyInviteInsight.EMPTY;
        }
        List<java.util.UUID> shiftIds = shifts.stream().map(Shift::getId).toList();
        List<com.reliever.matching.domain.ShiftInterest> invites =
                shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds);
        if (invites.isEmpty()) {
            return NearbyInviteInsight.EMPTY;
        }

        java.util.Map<java.util.UUID, Shift> byId = shifts.stream()
                .collect(Collectors.toMap(Shift::getId, Function.identity(), (a, b) -> a));

        int pending = 0;
        java.util.UUID pendingWorkerId = null;
        java.util.Set<java.util.UUID> pendingWorkerIds = new java.util.HashSet<>();

        for (com.reliever.matching.domain.ShiftInterest invite : invites) {
            Shift shift = byId.get(invite.getShiftId());
            if (invite.getStatus() == InterestStatus.INVITED
                    && shift != null
                    && (shift.getStatus() == ShiftStatus.MATCHING || shift.getStatus() == ShiftStatus.POSTED)) {
                pending++;
                pendingWorkerIds.add(invite.getWorkerId());
                if (pendingWorkerId == null) {
                    pendingWorkerId = invite.getWorkerId();
                }
            }
        }

        int declinedVisible = 0;
        for (com.reliever.matching.domain.ShiftInterest invite : invites) {
            if (invite.getStatus() == InterestStatus.WITHDRAWN
                    && !pendingWorkerIds.contains(invite.getWorkerId())) {
                declinedVisible++;
            }
        }

        String workerName = null;
        if (pendingWorkerId != null) {
            workerName = userRepository.findById(pendingWorkerId).map(User::getFullName).orElse(null);
        }

        boolean active = pending > 0 || declinedVisible > 0;
        return new NearbyInviteInsight(active, pending, declinedVisible, workerName);
    }

    private Integer computeShiftCompletionPercent(List<Shift> shifts) {
        int completed = 0;
        int cancelled = 0;
        for (Shift shift : shifts) {
            if (shift.getStatus() == ShiftStatus.COMPLETED) {
                completed++;
            } else if (shift.getStatus() == ShiftStatus.CANCELLED
                    || shift.getStatus() == ShiftStatus.EXPIRED) {
                cancelled++;
            }
        }
        int closed = completed + cancelled;
        if (closed == 0) {
            return null;
        }
        return (int) Math.round((completed * 100.0) / closed);
    }

    private Integer computeRequestAcceptPercent(List<Shift> shifts) {
        if (shifts.isEmpty()) {
            return null;
        }
        List<java.util.UUID> shiftIds = shifts.stream().map(Shift::getId).toList();
        List<com.reliever.matching.domain.ShiftInterest> invites =
                shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds);
        int accepted = 0;
        int declined = 0;
        for (com.reliever.matching.domain.ShiftInterest invite : invites) {
            if (invite.getStatus() == InterestStatus.WITHDRAWN) {
                declined++;
            } else if (invite.getStatus() == InterestStatus.INTERESTED
                    || invite.getStatus() == InterestStatus.INVITED) {
                // Count accepted only after leave pending; pending ignored for rate.
                if (invite.getStatus() == InterestStatus.INTERESTED) {
                    accepted++;
                }
            }
        }
        int resolved = accepted + declined;
        if (resolved == 0) {
            return null;
        }
        return (int) Math.round((accepted * 100.0) / resolved);
    }

    private ShopVicinityInsight computeShopVicinityInsight(Business business, List<WorkerProfile> workers) {
        if (business.getLatitude() == null || business.getLongitude() == null) {
            return new ShopVicinityInsight(0, null, null, 0, 0, formatShopCategory(business));
        }

        Set<java.util.UUID> verifiedUserIds = userRepository.findAll().stream()
                .filter(User::isVerified)
                .map(User::getId)
                .collect(Collectors.toSet());

        int verifiedOnline = 0;
        int categoryMatched = 0;
        int generalAvailable = 0;
        List<WorkerProfile> nearbyVerified = new java.util.ArrayList<>();

        for (WorkerProfile worker : workers) {
            if (!isAvailableNearby(worker, business)) {
                continue;
            }
            Set<com.reliever.common.domain.BusinessType> preferred =
                    ShiftMatchCriteria.decodeCategories(worker.getPreferredCategories());
            if (preferred.isEmpty()) {
                generalAvailable++;
            } else if (business.getBusinessType() != null && preferred.contains(business.getBusinessType())) {
                categoryMatched++;
            } else {
                continue;
            }
            if (verifiedUserIds.contains(worker.getUserId())) {
                verifiedOnline++;
                nearbyVerified.add(worker);
            }
        }

        int poolSize = categoryMatched + generalAvailable;
        Integer averageResponse = verifiedOnline > 0
                ? ShiftMatchingEstimator.estimateLikelyMatchMinutes(verifiedOnline, 0, false)
                : poolSize > 0
                        ? ShiftMatchingEstimator.estimateLikelyMatchMinutes(poolSize, 0, false)
                        : null;

        Integer averageArrival = ShiftMatchingEstimator.estimateAverageArrivalMinutes(nearbyVerified, business);

        return new ShopVicinityInsight(
                verifiedOnline,
                averageResponse,
                averageArrival,
                categoryMatched,
                generalAvailable,
                formatShopCategory(business)
        );
    }

    private String formatShopCategory(Business business) {
        if (business.getBusinessType() == null) {
            return "Worker";
        }
        String raw = business.getBusinessType().name().toLowerCase(Locale.ROOT);
        return raw.substring(0, 1).toUpperCase(Locale.ROOT) + raw.substring(1);
    }

    private ArrivalInsight computeArrivalInsight(List<Shift> activeShifts, Business business, List<WorkerProfile> workers) {
        Shift shift = activeShifts.stream()
                .filter(this::hasAssignedWorker)
                .min(Comparator.comparing(Shift::getShiftDate).thenComparing(Shift::getStartTime))
                .orElse(null);

        if (shift == null || shift.getAssignedWorkerId() == null) {
            return ArrivalInsight.empty();
        }

        WorkerProfile worker = workers.stream()
                .filter(profile -> shift.getAssignedWorkerId().equals(profile.getUserId()))
                .findFirst()
                .orElse(null);

        if (worker == null) {
            return new ArrivalInsight(null, shift.getRoleTitle(), shift.getId());
        }

        Double distanceKm = ShiftMatchCriteria.distanceKm(
                worker.getLatitude(),
                worker.getLongitude(),
                business.getLatitude(),
                business.getLongitude()
        );

        Integer minutes = ShiftMatchingEstimator.estimateArrivalMinutes(distanceKm, shift.getStatus());
        return new ArrivalInsight(minutes, shift.getRoleTitle(), shift.getId());
    }

    private MatchInsight computeMatchInsight(List<Shift> activeShifts, Business business, List<WorkerProfile> workers) {
        Shift shift = activeShifts.stream()
                .filter(this::isOpenForMatching)
                .sorted(matchShiftPriority())
                .findFirst()
                .orElse(null);

        if (shift != null) {
            int nearby = ShiftMatchingEstimator.countMatchingWorkers(workers, business, shift);
            int interested = shiftInterestRepository
                    .findByShiftIdAndStatusOrderByCreatedAtAsc(shift.getId(), InterestStatus.INTERESTED)
                    .size();
            int likelyMatch = ShiftMatchingEstimator.estimateLikelyMatchMinutes(
                    nearby,
                    interested,
                    shift.isUrgent()
            );
            return new MatchInsight(nearby, likelyMatch, shift.getRoleTitle(), shift.getId());
        }

        int nearby = countNearbyWorkersForShop(workers, business);
        Integer likelyMatch = nearby > 0
                ? ShiftMatchingEstimator.estimateLikelyMatchMinutes(nearby, 0, false)
                : null;
        return new MatchInsight(nearby, likelyMatch, null, null);
    }

    private Comparator<Shift> matchShiftPriority() {
        return Comparator
                .comparing(Shift::isUrgent).reversed()
                .thenComparing(shift -> shiftInterestCount(shift.getId()), Comparator.reverseOrder())
                .thenComparing(Shift::getShiftDate)
                .thenComparing(Shift::getStartTime);
    }

    private int shiftInterestCount(java.util.UUID shiftId) {
        return shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INTERESTED)
                .size();
    }

    private boolean isActiveShift(Shift shift, LocalDateTime now) {
        if (shift.getStatus() == ShiftStatus.COMPLETED || shift.getStatus() == ShiftStatus.CANCELLED
                || shift.getStatus() == ShiftStatus.EXPIRED) {
            return false;
        }
        if (isOpenForMatching(shift)) {
            LocalDateTime start = LocalDateTime.of(shift.getShiftDate(), shift.getStartTime());
            return start.isAfter(now);
        }
        return hasAssignedWorker(shift);
    }

    private boolean isOpenForMatching(Shift shift) {
        return shift.getStatus() == ShiftStatus.POSTED || shift.getStatus() == ShiftStatus.MATCHING;
    }

    private boolean hasAssignedWorker(Shift shift) {
        return shift.getStatus() == ShiftStatus.ASSIGNED
                || shift.getStatus() == ShiftStatus.EN_ROUTE
                || shift.getStatus() == ShiftStatus.CHECKED_IN;
    }

    private int countNearbyWorkersForShop(List<WorkerProfile> workers, Business business) {
        int count = 0;
        for (WorkerProfile worker : workers) {
            if (isNearbyForShop(worker, business)) {
                count++;
            }
        }
        return count;
    }

    private boolean isNearbyForShop(WorkerProfile worker, Business business) {
        if (!isAvailableNearby(worker, business)) {
            return false;
        }
        Set<com.reliever.common.domain.BusinessType> preferred =
                ShiftMatchCriteria.decodeCategories(worker.getPreferredCategories());
        if (!preferred.isEmpty() && !preferred.contains(business.getBusinessType())) {
            return false;
        }
        return true;
    }

    private boolean isAvailableNearby(WorkerProfile worker, Business business) {
        if (worker.getAvailabilityStatus() == null
                || worker.getAvailabilityStatus() == AvailabilityStatus.UNAVAILABLE) {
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

    private record ArrivalInsight(Integer minutes, String roleTitle, java.util.UUID shiftId) {
        static ArrivalInsight empty() {
            return new ArrivalInsight(null, null, null);
        }
    }

    private record MatchInsight(
            int nearbyCount,
            Integer likelyMatchMinutes,
            String roleTitle,
            java.util.UUID shiftId
    ) {
    }

    private record ShopVicinityInsight(
            int verifiedWorkersOnline,
            Integer averageResponseMinutes,
            Integer averageArrivalMinutes,
            int categoryWorkersAvailable,
            int generalWorkersAvailable,
            String businessCategoryLabel
    ) {
    }

    private record NearbyInviteInsight(
            boolean active,
            int pendingCount,
            int declinedCount,
            String workerName
    ) {
        static final NearbyInviteInsight EMPTY = new NearbyInviteInsight(false, 0, 0, null);
    }
}
