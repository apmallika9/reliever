package com.reliever.auth.otp;

public record OtpDeliveryResult(
        String message,
        String devOtp,
        OtpProvider deliveryMode
) {
}
