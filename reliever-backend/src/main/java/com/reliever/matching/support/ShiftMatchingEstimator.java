package com.reliever.matching.support;

import com.reliever.common.domain.ShiftStatus;
import com.reliever.business.domain.Business;
import com.reliever.shift.domain.Shift;
import com.reliever.worker.domain.WorkerProfile;

import java.util.ArrayList;
import java.util.List;

public final class ShiftMatchingEstimator {

    private static final double AVG_TRAVEL_SPEED_KMH = 25.0;
    private static final int MIN_ARRIVAL_MINUTES = 8;
    private static final int PARKING_BUFFER_MINUTES = 10;

    private ShiftMatchingEstimator() {
    }

    public static int countMatchingWorkers(List<WorkerProfile> workers, Business business, Shift shift) {
        int count = 0;
        for (WorkerProfile worker : workers) {
            if (ShiftMatchCriteria.matchesForNotify(worker, business, shift)) {
                count++;
            }
        }
        return count;
    }

    public static int estimateLikelyMatchMinutes(int nearbyWorkers, int interestedWorkers, boolean urgent) {
        int minutes;
        if (interestedWorkers >= 3) {
            minutes = 8;
        } else if (interestedWorkers >= 1) {
            minutes = 12;
        } else if (nearbyWorkers >= 8) {
            minutes = 12;
        } else if (nearbyWorkers >= 5) {
            minutes = 18;
        } else if (nearbyWorkers >= 2) {
            minutes = 25;
        } else if (nearbyWorkers == 1) {
            minutes = 35;
        } else {
            minutes = 60;
        }
        if (urgent) {
            minutes = Math.max(5, (int) Math.round(minutes * 0.75));
        }
        return minutes;
    }

    public static Integer estimateArrivalMinutes(
            Double distanceKm,
            ShiftStatus status
    ) {
        if (status == ShiftStatus.CHECKED_IN) {
            return 1;
        }
        if (distanceKm == null) {
            return null;
        }
        double travelHours = distanceKm / AVG_TRAVEL_SPEED_KMH;
        int minutes = (int) Math.round(travelHours * 60) + PARKING_BUFFER_MINUTES;
        if (status == ShiftStatus.EN_ROUTE) {
            minutes = (int) Math.round(minutes * 0.45);
        }
        return Math.max(MIN_ARRIVAL_MINUTES, minutes);
    }

    public static Integer estimateAverageArrivalMinutes(List<WorkerProfile> workers, Business business) {
        if (business.getLatitude() == null || business.getLongitude() == null) {
            return null;
        }
        List<Integer> estimates = new ArrayList<>();
        for (WorkerProfile worker : workers) {
            Double distanceKm = ShiftMatchCriteria.distanceKm(
                    worker.getLatitude(),
                    worker.getLongitude(),
                    business.getLatitude(),
                    business.getLongitude()
            );
            Integer minutes = estimateArrivalMinutes(distanceKm, ShiftStatus.ASSIGNED);
            if (minutes != null) {
                estimates.add(minutes);
            }
        }
        if (estimates.isEmpty()) {
            return null;
        }
        double average = estimates.stream().mapToInt(Integer::intValue).average().orElse(0);
        return (int) Math.round(average);
    }
}
