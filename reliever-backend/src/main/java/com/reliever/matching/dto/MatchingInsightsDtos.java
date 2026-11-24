package com.reliever.matching.dto;

import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.List;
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
            String businessCategoryLabel,
            Integer shiftCompletionPercent,
            Integer requestAcceptPercent,
            boolean nearbyInviteActive,
            int nearbyInvitePendingCount,
            int nearbyInviteDeclinedCount,
            String nearbyInviteWorkerName
    ) {
    }

    public record NearbyWorkerResponse(
            UUID workerId,
            String fullName,
            String roleHeadline,
            String skillsSummary,
            double distanceKm,
            int etaMinutes,
            double ratingAvg,
            int completedShifts,
            int reliabilityPercent,
            boolean verified,
            boolean categoryMatch,
            boolean openToAny,
            List<String> badges,
            boolean invitePending,
            UUID inviteShiftId,
            boolean inviteDeclined
    ) {
    }

    public record NearbyWorkersResponse(
            List<NearbyWorkerResponse> workers,
            String sort
    ) {
    }

    public record InviteWorkerRequest(
            @NotNull UUID workerId,
            @Min(1) int payInr,
            @NotNull java.time.LocalDate shiftDate,
            @NotNull java.time.LocalTime startTime,
            @NotNull java.time.LocalTime endTime,
            @Size(max = 500) String notes
    ) {
    }

    public record InviteWorkerResponse(
            UUID shiftId,
            UUID workerId,
            String workerName,
            String message
    ) {
    }
}
