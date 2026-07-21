package com.reliever.auth.otp;

import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

@Service
@ConditionalOnProperty(name = "reliever.security.otp.provider", havingValue = "MSG91")
public class Msg91OtpDeliveryService implements OtpDeliveryService {

    private static final Logger log = LoggerFactory.getLogger(Msg91OtpDeliveryService.class);

    private final RelieverProperties properties;

    public Msg91OtpDeliveryService(RelieverProperties properties) {
        this.properties = properties;
    }

    @Override
    public OtpDeliveryResult deliver(String phone, String otp) {
        var msg91 = properties.security().otp().msg91();
        if (msg91 == null || isBlank(msg91.authKey()) || isBlank(msg91.templateId())) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "MSG91_NOT_CONFIGURED",
                    "MSG91 OTP provider is not configured"
            );
        }

        // Integrate MSG91 OTP API here (authKey, templateId, senderId).
        log.info("MSG91 OTP dispatch requested for {}", maskPhone(phone));
        return new OtpDeliveryResult(
                "If the phone number is valid, an OTP has been sent.",
                null,
                OtpProvider.MSG91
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
