package com.reliever.worker.support;

/**
 * Reputation score for workers — used on profile and shown to businesses.
 * Factors: on-time arrival, shift completion, employer ratings,
 * low cancellation, quick response to requests.
 */
public final class WorkerReliability {

    private WorkerReliability() {
    }

    public record Score(
            int percent,
            int onTimePercent,
            int completionPercent,
            int ratingPercent,
            int lowCancellationPercent,
            int responsePercent
    ) {
    }

    public static Score compute(
            double ratingAvg,
            int completedShifts,
            int cancelledShifts,
            int lateArrivals,
            Integer averageResponseMinutes
    ) {
        int closed = completedShifts + cancelledShifts;
        double effectiveRating = ratingAvg > 0
                ? ratingAvg
                : (completedShifts == 0 ? 5.0 : 4.5);

        int onTime = Math.max(0, 100 - (lateArrivals * 15));
        int completion = closed == 0
                ? 100
                : (int) Math.round((completedShifts * 100.0) / closed);
        int rating = (int) Math.round((effectiveRating / 5.0) * 100);
        double cancelRate = closed == 0 ? 0.0 : (cancelledShifts * 100.0) / closed;
        int lowCancel = (int) Math.round(Math.max(0, 100.0 - cancelRate));
        int response = responsePercent(averageResponseMinutes, completedShifts);

        int percent = (int) Math.round(
                (onTime + completion + rating + lowCancel + response) / 5.0
        );
        percent = Math.max(0, Math.min(100, percent));

        return new Score(percent, onTime, completion, rating, lowCancel, response);
    }

    /** Lightweight estimate when only rating + completed history is available. */
    public static int estimatePercent(double ratingAvg, int completedShifts) {
        return compute(ratingAvg, completedShifts, 0, 0, null).percent();
    }

    private static int responsePercent(Integer averageResponseMinutes, int completedShifts) {
        if (averageResponseMinutes == null) {
            // Benefit of the doubt until response timing is tracked.
            return completedShifts == 0 ? 100 : 92;
        }
        int minutes = averageResponseMinutes;
        if (minutes <= 2) {
            return 100;
        }
        if (minutes <= 5) {
            return 95;
        }
        if (minutes <= 10) {
            return 85;
        }
        if (minutes <= 20) {
            return 70;
        }
        return 55;
    }
}
