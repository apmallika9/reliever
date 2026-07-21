package com.reliever.shop.dto;

import com.reliever.common.domain.ShopType;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.util.UUID;

public final class ShopDtos {

    private ShopDtos() {
    }

    public record OnboardingRequest(
            @NotBlank @Size(max = 120) String ownerName,
            @NotBlank @Size(max = 160) String shopName,
            @NotNull ShopType shopType,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record UpdateShopRequest(
            @NotBlank @Size(max = 120) String ownerName,
            @NotBlank @Size(max = 160) String shopName,
            @NotNull ShopType shopType,
            @NotBlank @Size(max = 255) String addressLine,
            @NotBlank @Size(max = 120) String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record ShopResponse(
            UUID id,
            String name,
            ShopType shopType,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude,
            String ownerName,
            String ownerPhone
    ) {
    }
}
