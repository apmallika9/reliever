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
import com.reliever.shop.domain.Shop;
import com.reliever.shop.repository.ShopRepository;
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
import java.util.stream.Collectors;

@Service
public class MatchingInsightsService {

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final ShopRepository shopRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final UserRepository userRepository;

    public MatchingInsightsService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            ShopRepository shopRepository,
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.shopRepository = shopRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
    }

    @Transactional(readOnly = true)
    public MatchingInsightsResponse getInsights() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shop shop = shopRepository.findFirstByOwnerId(owner.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHOP_NOT_FOUND", "Shop not found"));

        List<Shift> shifts = shiftRepository.findByShopIdOrderByCreatedAtDesc(shop.getId());
        LocalDateTime now = LocalDateTime.now();
        List<Shift> activeShifts = shifts.stream()
                .filter(shift -> isActiveShift(shift, now))
                .toList();

        List<WorkerProfile> workers = workerProfileRepository.findAll();

        ArrivalInsight arrival = computeArrivalInsight(activeShifts, shop, workers);
        MatchInsight match = computeMatchInsight(activeShifts, shop, workers);
        ShopVicinityInsight vicinity = computeShopVicinityInsight(shop, workers);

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
                vicinity.shopCategoryLabel()
        );
    }

    private ShopVicinityInsight computeShopVicinityInsight(Shop shop, List<WorkerProfile> workers) {
        if (shop.getLatitude() == null || shop.getLongitude() == null) {
            return new ShopVicinityInsight(0, null, null, 0, 0, formatShopCategory(shop));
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
            if (!isAvailableNearby(worker, shop)) {
                continue;
            }
            Set<com.reliever.common.domain.ShopType> preferred =
                    ShiftMatchCriteria.decodeCategories(worker.getPreferredCategories());
            if (preferred.isEmpty()) {
                generalAvailable++;
            } else if (shop.getShopType() != null && preferred.contains(shop.getShopType())) {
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

        Integer averageArrival = ShiftMatchingEstimator.estimateAverageArrivalMinutes(nearbyVerified, shop);

        return new ShopVicinityInsight(
                verifiedOnline,
                averageResponse,
                averageArrival,
                categoryMatched,
                generalAvailable,
                formatShopCategory(shop)
        );
    }

    private String formatShopCategory(Shop shop) {
        if (shop.getShopType() == null) {
            return "Worker";
        }
        String raw = shop.getShopType().name().toLowerCase(Locale.ROOT);
        return raw.substring(0, 1).toUpperCase(Locale.ROOT) + raw.substring(1);
    }

    private ArrivalInsight computeArrivalInsight(List<Shift> activeShifts, Shop shop, List<WorkerProfile> workers) {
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
                shop.getLatitude(),
                shop.getLongitude()
        );

        Integer minutes = ShiftMatchingEstimator.estimateArrivalMinutes(distanceKm, shift.getStatus());
        return new ArrivalInsight(minutes, shift.getRoleTitle(), shift.getId());
    }

    private MatchInsight computeMatchInsight(List<Shift> activeShifts, Shop shop, List<WorkerProfile> workers) {
        Shift shift = activeShifts.stream()
                .filter(this::isOpenForMatching)
                .sorted(matchShiftPriority())
                .findFirst()
                .orElse(null);

        if (shift != null) {
            int nearby = ShiftMatchingEstimator.countMatchingWorkers(workers, shop, shift);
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

        int nearby = countNearbyWorkersForShop(workers, shop);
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
        if (shift.getStatus() == ShiftStatus.COMPLETED || shift.getStatus() == ShiftStatus.CANCELLED) {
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

    private int countNearbyWorkersForShop(List<WorkerProfile> workers, Shop shop) {
        int count = 0;
        for (WorkerProfile worker : workers) {
            if (isNearbyForShop(worker, shop)) {
                count++;
            }
        }
        return count;
    }

    private boolean isNearbyForShop(WorkerProfile worker, Shop shop) {
        if (!isAvailableNearby(worker, shop)) {
            return false;
        }
        Set<com.reliever.common.domain.ShopType> preferred =
                ShiftMatchCriteria.decodeCategories(worker.getPreferredCategories());
        if (!preferred.isEmpty() && !preferred.contains(shop.getShopType())) {
            return false;
        }
        return true;
    }

    private boolean isAvailableNearby(WorkerProfile worker, Shop shop) {
        if (worker.getAvailabilityStatus() == null
                || worker.getAvailabilityStatus() == AvailabilityStatus.UNAVAILABLE) {
            return false;
        }
        Double distance = ShiftMatchCriteria.distanceKm(
                worker.getLatitude(),
                worker.getLongitude(),
                shop.getLatitude(),
                shop.getLongitude()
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
            String shopCategoryLabel
    ) {
    }
}
