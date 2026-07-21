package com.reliever.auth.otp;

import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

@Service
@ConditionalOnProperty(name = "reliever.security.otp.provider", havingValue = "TWILIO")
public class TwilioOtpDeliveryService implements OtpDeliveryService {

    private static final Logger log = LoggerFactory.getLogger(TwilioOtpDeliveryService.class);

    private final RelieverProperties properties;

    public TwilioOtpDeliveryService(RelieverProperties properties) {
        this.properties = properties;
    }

    @Override
    public OtpDeliveryResult deliver(String phone, String otp) {
        var twilio = properties.security().otp().twilio();
        if (twilio == null || isBlank(twilio.accountSid()) || isBlank(twilio.authToken())) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "TWILIO_NOT_CONFIGURED",
                    "Twilio OTP provider is not configured"
            );
        }

        // Integrate Twilio REST API here (accountSid, authToken, fromNumber).
        log.info("Twilio OTP dispatch requested for {}", maskPhone(phone));
        return new OtpDeliveryResult(
                "If the phone number is valid, an OTP has been sent.",
                null,
                OtpProvider.TWILIO
        );
    }

    private String maskPhone(String phone) {
        if (phone.length() < 4) {
            return "****";
        }
        return "****" + phone.substring(phone.length() - 4);
    }

    private boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
