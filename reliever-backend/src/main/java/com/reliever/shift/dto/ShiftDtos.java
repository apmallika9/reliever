package com.reliever.shift.dto;

import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.PaymentStatus;
import com.reliever.common.domain.ShiftStatus;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public final class ShiftDtos {

    private ShiftDtos() {
    }

    public record CreateShiftRequest(
            @NotBlank @Size(max = 120) String roleTitle,
            @NotNull LocalDate shiftDate,
            @NotNull LocalTime startTime,
            @NotNull LocalTime endTime,
            @Min(1) int payInr,
            @Size(max = 255) String skillsRequired,
            @NotNull GenderPreference genderPreference,
            boolean urgent
    ) {
    }

    public record UpdateShiftRequest(
            @NotBlank @Size(max = 120) String roleTitle,
            @NotNull LocalDate shiftDate,
            @NotNull LocalTime startTime,
            @NotNull LocalTime endTime,
            @Min(1) int payInr,
            @Size(max = 255) String skillsRequired,
            @NotNull GenderPreference genderPreference,
            boolean urgent
    ) {
    }

    public record ShiftResponse(
            UUID id,
            UUID businessId,
            String businessName,
            String roleTitle,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired,
            GenderPreference genderPreference,
            ShiftStatus status,
            boolean urgent,
            UUID assignedWorkerId,
            String assignedWorkerName,
            int interestedWorkerCount,
            Integer nearbyWorkerCount,
            Integer expectedMatchMinutes,
            Integer estimatedArrivalMinutes,
            String startOtp,
            String endOtp,
            PaymentStatus paymentStatus,
            boolean lateArrival,
            Integer workerRatingStars,
            Integer businessRatingStars,
            boolean businessInvite,
            String invitedWorkerName
    ) {
    }

    public record AssignWorkerRequest(@NotNull UUID workerId) {
    }

    public record RateWorkerRequest(
            @Min(1) @Max(5) int stars,
            @Size(max = 500) String comment
    ) {
    }

    public record CandidateResponse(
            UUID workerId,
            String workerName,
            double rating,
            int completedShifts,
            double distanceKm,
            boolean verified,
            java.util.List<String> badges,
            int reliabilityScore
    ) {
    }

    public record CandidateListResponse(UUID shiftId, List<CandidateResponse> candidates) {
    }

    public record SearchProgressResponse(
            UUID shiftId,
            String roleTitle,
            ShiftStatus status,
            boolean urgent,
            int workersNotified,
            int workersViewed,
            int workersAccepted,
            boolean searching
    ) {
    }
}
