package com.reliever.auth.otp;

import com.reliever.config.RelieverProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Service;

@Service
@ConditionalOnProperty(name = "reliever.security.otp.provider", havingValue = "DEV_UI", matchIfMissing = true)
public class DevUiOtpDeliveryService implements OtpDeliveryService {

    private static final Logger log = LoggerFactory.getLogger(DevUiOtpDeliveryService.class);

    private final RelieverProperties properties;

    public DevUiOtpDeliveryService(RelieverProperties properties) {
        this.properties = properties;
    }

    @Override
    public OtpDeliveryResult deliver(String phone, String otp) {
        // Never log the raw OTP — even in DEV_UI (codes are returned via API when expose-in-response=true).
        log.info(
                "DEV_UI OTP generated for {} (exposeInResponse={})",
                maskPhone(phone),
                properties.security().otp().exposeInResponse()
        );
        if (properties.security().otp().exposeInResponse()) {
            return new OtpDeliveryResult(
                    "OTP generated for testing. Enter the code shown below.",
                    otp,
                    OtpProvider.DEV_UI
            );
        }
        return new OtpDeliveryResult(
                "If the phone number is valid, an OTP has been sent.",
                null,
                OtpProvider.DEV_UI
        );
    }

    private String maskPhone(String phone) {
        if (phone.length() < 4) {
            return "****";
        }
        return "****" + phone.substring(phone.length() - 4);
    }
}
