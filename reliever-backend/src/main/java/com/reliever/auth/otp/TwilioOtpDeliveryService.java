package com.reliever.auth.otp;

import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;

/**
 * Sends OTP SMS via Twilio Messages API.
 */
@Service
@ConditionalOnProperty(name = "reliever.security.otp.provider", havingValue = "TWILIO")
public class TwilioOtpDeliveryService implements OtpDeliveryService {

    private static final Logger log = LoggerFactory.getLogger(TwilioOtpDeliveryService.class);

    private final RelieverProperties properties;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .build();

    public TwilioOtpDeliveryService(RelieverProperties properties) {
        this.properties = properties;
    }

    @Override
    public OtpDeliveryResult deliver(String phone, String otp) {
        var twilio = properties.security().otp().twilio();
        if (twilio == null
                || isBlank(twilio.accountSid())
                || isBlank(twilio.authToken())
                || isBlank(twilio.fromNumber())) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "TWILIO_NOT_CONFIGURED",
                    "Twilio OTP provider is not configured"
            );
        }

        String to = normalizeE164(phone);
        String body = "Your Reliever verification code is " + otp + ". It expires in a few minutes.";

        try {
            URI uri = URI.create(
                    "https://api.twilio.com/2010-04-01/Accounts/"
                            + twilio.accountSid()
                            + "/Messages.json"
            );
            String form = "To=" + encode(to)
                    + "&From=" + encode(twilio.fromNumber())
                    + "&Body=" + encode(body);
            String basic = Base64.getEncoder().encodeToString(
                    (twilio.accountSid() + ":" + twilio.authToken()).getBytes(StandardCharsets.UTF_8)
            );

            HttpRequest request = HttpRequest.newBuilder(uri)
                    .timeout(Duration.ofSeconds(10))
                    .header("Authorization", "Basic " + basic)
                    .header("Content-Type", "application/x-www-form-urlencoded")
                    .POST(HttpRequest.BodyPublishers.ofString(form, StandardCharsets.UTF_8))
                    .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                log.warn(
                        "Twilio OTP failed for {}: HTTP {} body={}",
                        maskPhone(phone),
                        response.statusCode(),
                        truncate(response.body())
                );
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "TWILIO_SEND_FAILED",
                        "Unable to send OTP right now. Please try again."
                );
            }

            log.info("Twilio OTP dispatched for {}", maskPhone(phone));
            return new OtpDeliveryResult(
                    "If the phone number is valid, an OTP has been sent.",
                    null,
                    OtpProvider.TWILIO
            );
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            log.error("Twilio OTP request error for {}: {}", maskPhone(phone), ex.getMessage());
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "TWILIO_SEND_FAILED",
                    "Unable to send OTP right now. Please try again."
            );
        }
    }

    private static String normalizeE164(String phone) {
        String trimmed = phone == null ? "" : phone.trim();
        if (trimmed.startsWith("+")) {
            return trimmed;
        }
        String digits = trimmed.replaceAll("\\D", "");
        if (digits.isEmpty()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_PHONE", "Invalid phone number for SMS");
        }
        return "+" + digits;
    }

    private static String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }

    private static String truncate(String value) {
        if (value == null) {
            return "";
        }
        return value.length() <= 200 ? value : value.substring(0, 200);
    }

    private static String maskPhone(String phone) {
        if (phone == null || phone.length() < 4) {
            return "****";
        }
        return "****" + phone.substring(phone.length() - 4);
    }

    private static boolean isBlank(String value) {
        return value == null || value.isBlank();
    }
}
