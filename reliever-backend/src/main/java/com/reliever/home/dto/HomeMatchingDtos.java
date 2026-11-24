package com.reliever.home.dto;

import com.reliever.common.domain.HomeServiceType;
import com.reliever.common.domain.ShiftStatus;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public final class HomeMatchingDtos {

    private HomeMatchingDtos() {
    }

    public record MatchingInsightsResponse(
            int verifiedWorkersOnline,
            Integer averageResponseMinutes,
            Integer averageArrivalMinutes,
            int homeWorkersAvailable,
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
            List<String> badges,
            List<HomeServiceType> homeCategories,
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
            @NotNull HomeServiceType serviceType,
            @Min(1) int payInr,
            @NotNull LocalDate shiftDate,
            @NotNull LocalTime startTime,
            @NotNull LocalTime endTime,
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

    public record HomeRequestResponse(
            UUID id,
            HomeServiceType serviceType,
            String roleTitle,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            ShiftStatus status,
            UUID assignedWorkerId,
            String assignedWorkerName,
            boolean homeInvite,
            String invitedWorkerName
    ) {
    }
}
