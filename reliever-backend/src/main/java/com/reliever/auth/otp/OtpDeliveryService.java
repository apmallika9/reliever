package com.reliever.auth.otp;

public interface OtpDeliveryService {

    OtpDeliveryResult deliver(String phone, String otp);
}
