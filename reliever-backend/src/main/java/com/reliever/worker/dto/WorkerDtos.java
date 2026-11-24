package com.reliever.worker.dto;

import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.domain.BusinessType;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerGender;
import com.reliever.worker.domain.WorkerVehicle;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import java.util.UUID;

public final class WorkerDtos {

    private WorkerDtos() {
    }

    public record UpsertProfileRequest(
            @NotBlank @Size(max = 120) String fullName,
            @Size(max = 1000) String skills,
            List<BusinessType> preferredCategories,
            List<com.reliever.common.domain.HomeServiceType> preferredHomeCategories,
            WorkerGender gender,
            @NotNull AvailabilityStatus availabilityStatus,
            LocalTime availableUntil,
            WorkerVehicle vehicle,
            Double latitude,
            Double longitude,
            @Size(max = 255) String locationLabel,
            @Min(1) @Max(50) Integer workRadiusKm
    ) {
    }

    public record ProfileResponse(
            UUID userId,
            String fullName,
            String phone,
            String skills,
            List<BusinessType> preferredCategories,
            List<com.reliever.common.domain.HomeServiceType> preferredHomeCategories,
            WorkerGender gender,
            AvailabilityStatus availabilityStatus,
            LocalTime availableUntil,
            WorkerVehicle vehicle,
            double ratingAvg,
            int completedShifts,
            Double latitude,
            Double longitude,
            String locationLabel,
            int workRadiusKm,
            String profilePhotoUrl,
            boolean hasAadhaar,
            String aadhaarVerificationStatus
    ) {
    }

    public record PresignUploadRequest(
            @NotBlank @Size(max = 200) String fileName,
            @NotBlank @Size(max = 100) String contentType
    ) {
    }

    public record PresignUploadResponse(
            String uploadUrl,
            String objectKey,
            String method,
            String contentType,
            long expiresInSeconds
    ) {
    }

    public record ConfirmUploadRequest(
            @NotBlank @Size(max = 512) String objectKey,
            @NotBlank @Size(max = 100) String contentType
    ) {
    }

    public record JobCardResponse(
            UUID id,
            String roleTitle,
            String businessName,
            BusinessType businessType,
            com.reliever.common.domain.HomeServiceType homeServiceType,
            boolean homeJob,
            String locality,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired,
            GenderPreference genderPreference,
            boolean urgent,
            ShiftStatus status,
            Double distanceKm,
            boolean interested,
            boolean invited
    ) {
    }

    public record JobDetailResponse(
            UUID id,
            String roleTitle,
            String businessName,
            BusinessType businessType,
            com.reliever.common.domain.HomeServiceType homeServiceType,
            boolean homeJob,
            String addressLine,
            String locality,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired,
            GenderPreference genderPreference,
            boolean urgent,
            ShiftStatus status,
            Double distanceKm,
            boolean interested,
            boolean invited,
            Double businessLatitude,
            Double businessLongitude
    ) {
    }

    public record MyShiftResponse(
            UUID id,
            String roleTitle,
            String businessName,
            BusinessType businessType,
            String locality,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            boolean urgent,
            ShiftStatus status,
            String workerRelation,
            String paymentStatus,
            boolean lateArrival,
            Integer businessRatingStars,
            Integer workerRatingStars
    ) {
    }

    public record LiveAvailabilityResponse(
            int businessesSearching,
            int matchingYourSkills,
            int estimatedNextJobMinutes
    ) {
    }

    public record VerifyOtpRequest(
            @NotBlank @jakarta.validation.constraints.Pattern(
                    regexp = "^\\d{6}$",
                    message = "OTP must be 6 digits"
            ) String otp
    ) {
    }

    public record RateBusinessRequest(
            @jakarta.validation.constraints.Min(1) @jakarta.validation.constraints.Max(5) int stars,
            @Size(max = 500) String comment
    ) {
    }
}
