package com.reliever.matching.dto;

import java.util.UUID;

public final class MatchingInsightsDtos {

    private MatchingInsightsDtos() {
    }

    public record MatchingInsightsResponse(
            Integer estimatedArrivalMinutes,
            String arrivalShiftRole,
            UUID arrivalShiftId,
            Integer nearbyWorkerCount,
            Integer likelyMatchMinutes,
            String matchShiftRole,
            UUID matchShiftId,
            int verifiedWorkersOnline,
            Integer averageResponseMinutes,
            Integer averageArrivalMinutes,
            int categoryWorkersAvailable,
            int generalWorkersAvailable,
            String businessCategoryLabel
    ) {
    }
}
