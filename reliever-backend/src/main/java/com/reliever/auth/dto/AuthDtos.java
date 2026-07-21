package com.reliever.auth.dto;

import com.reliever.common.domain.UserRole;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

public final class AuthDtos {

    private AuthDtos() {
    }

    public enum AuthIntent {
        LOGIN,
        SIGNUP
    }

    public record OtpRequest(
            @NotBlank
            @Pattern(regexp = "^\\+?[1-9]\\d{7,14}$", message = "Invalid phone number")
            String phone,
            @NotNull UserRole role,
            @NotNull AuthIntent intent
    ) {
    }

    public record OtpVerifyRequest(
            @NotBlank String phone,
            @NotBlank
            @Pattern(regexp = "^\\d{6}$", message = "OTP must be 6 digits")
            String otp
    ) {
    }

    public record OtpRequestResponse(
            String message,
            String devOtp,
            String deliveryMode
    ) {
    }

    public record AuthResponse(
            String accessToken,
            String tokenType,
            long expiresInSeconds,
            boolean onboardingComplete
    ) {
    }

    public record MessageResponse(String message) {
    }
}
