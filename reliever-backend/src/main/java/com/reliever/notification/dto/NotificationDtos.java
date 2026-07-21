package com.reliever.notification.dto;

import com.reliever.notification.domain.WorkerDeviceToken.Platform;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public final class NotificationDtos {

    private NotificationDtos() {
    }

    public record RegisterDeviceTokenRequest(
            @NotBlank
            @Size(max = 512)
            String token,
            Platform platform
    ) {
    }

    public record UnregisterDeviceTokenRequest(
            @NotBlank
            @Size(max = 512)
            String token
    ) {
    }

    public record MessageResponse(String message) {
    }
}
