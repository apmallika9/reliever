package com.reliever.home.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public final class HomeDtos {

    private HomeDtos() {
    }

    public record OnboardingRequest(
            @NotBlank @Size(max = 120) String fullName,
            @NotBlank @Size(max = 160) String displayName,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record UpdateHomeRequest(
            @NotBlank @Size(max = 120) String fullName,
            @NotBlank @Size(max = 160) String displayName,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record HomeProfileResponse(
            UUID id,
            String displayName,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude,
            String fullName,
            String phone
    ) {
    }
}
