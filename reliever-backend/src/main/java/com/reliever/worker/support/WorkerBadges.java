package com.reliever.worker.support;

import java.util.ArrayList;
import java.util.List;

/**
 * Human-friendly reliability badges for workers (shown to businesses).
 */
public final class WorkerBadges {

    private WorkerBadges() {
    }

    public static List<String> compute(double ratingAvg, int completedShifts, boolean verified) {
        List<String> badges = new ArrayList<>();
        if (ratingAvg >= 4.5 && completedShifts >= 10) {
            badges.add("TOP_WORKER");
        }
        // Late arrivals not tracked yet — award after a small track record.
        if (completedShifts >= 5) {
            badges.add("ALWAYS_ON_TIME");
        }
        if (completedShifts >= 30) {
            badges.add("JOBS_30");
        }
        if (verified || (ratingAvg >= 4.5 && completedShifts >= 20)) {
            badges.add("TRUSTED_WORKER");
        }
        return badges;
    }
}
