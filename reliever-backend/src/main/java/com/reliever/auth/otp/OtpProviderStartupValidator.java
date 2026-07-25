package com.reliever.auth.otp;

import com.reliever.config.RelieverProperties;
import com.reliever.config.RelieverProperties.OtpProviderSetting;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

import java.util.Arrays;

/**
 * Ensures production never boots with on-screen OTP (DEV_UI) or OTP leakage.
 * Dev profile keeps DEV_UI + expose-in-response for Flutter web testing.
 */
@Component
public class OtpProviderStartupValidator implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(OtpProviderStartupValidator.class);

    private final RelieverProperties properties;
    private final Environment environment;

    public OtpProviderStartupValidator(RelieverProperties properties, Environment environment) {
        this.properties = properties;
        this.environment = environment;
    }

    @Override
    public void run(ApplicationArguments args) {
        var otp = properties.security().otp();
        OtpProviderSetting provider = otp.provider();
        boolean prod = Arrays.asList(environment.getActiveProfiles()).contains("prod");

        log.info(
                "OTP mode: provider={} exposeInResponse={} profiles={}",
                provider,
                otp.exposeInResponse(),
                Arrays.toString(environment.getActiveProfiles())
        );

        if (!prod) {
            if (provider == OtpProviderSetting.DEV_UI && otp.exposeInResponse()) {
                log.info("Dev OTP mode active — codes are returned in API responses for UI testing");
            }
            return;
        }

        if (provider == null) {
            throw new IllegalStateException(
                    "Production requires RELIEVER_OTP_PROVIDER=MSG91 or TWILIO (DEV_UI is not allowed)"
            );
        }
        if (provider == OtpProviderSetting.DEV_UI) {
            throw new IllegalStateException(
                    "Production refuses DEV_UI OTP provider. Set RELIEVER_OTP_PROVIDER=MSG91 or TWILIO"
            );
        }
        if (otp.exposeInResponse()) {
            throw new IllegalStateException(
                    "Production refuses expose-in-response for OTP. Leave RELIEVER_OTP_EXPOSE_IN_RESPONSE unset/false"
            );
        }

        if (provider == OtpProviderSetting.MSG91) {
            var msg91 = otp.msg91();
            if (msg91 == null || isBlank(msg91.authKey()) || isBlank(msg91.templateId())) {
                throw new IllegalStateException(
                        "MSG91 selected but RELIEVER_MSG91_AUTH_KEY / RELIEVER_MSG91_TEMPLATE_ID are missing"
                );
            }
        }
        if (provider == OtpProviderSetting.TWILIO) {
            var twilio = otp.twilio();
            if (twilio == null
                    || isBlank(twilio.accountSid())
                    || isBlank(twilio.authToken())
                    || isBlank(twilio.fromNumber())) {
                throw new IllegalStateException(
                        "TWILIO selected but RELIEVER_TWILIO_ACCOUNT_SID / AUTH_TOKEN / FROM_NUMBER are missing"
                );
            }
        }
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
