package com.reliever.business.dto;

import com.reliever.common.domain.BusinessType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

/**
 * API field names aligned with Business domain.
 */
public final class BusinessDtos {

    private BusinessDtos() {
    }

    public record OnboardingRequest(
            @NotBlank @Size(max = 120) String ownerName,
            @NotBlank @Size(max = 160) String businessName,
            @NotNull BusinessType businessType,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record UpdateBusinessRequest(
            @NotBlank @Size(max = 120) String ownerName,
            @NotBlank @Size(max = 160) String businessName,
            @NotNull BusinessType businessType,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record BusinessResponse(
            UUID id,
            String name,
            BusinessType businessType,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude,
            String ownerName,
            String ownerPhone
    ) {
    }
}
