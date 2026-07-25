package com.reliever.auth.otp;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.HashMap;
import java.util.Map;

/**
 * Sends OTP via MSG91 Send OTP API (v5). Preferred for India mobile numbers.
 *
 * <p>Requires a Flow/OTP template that accepts a variable for the OTP code
 * (typically {@code ##OTP##} or mapped via MSG91 template variables).
 */
@Service
@ConditionalOnProperty(name = "reliever.security.otp.provider", havingValue = "MSG91")
public class Msg91OtpDeliveryService implements OtpDeliveryService {

    private static final Logger log = LoggerFactory.getLogger(Msg91OtpDeliveryService.class);
    private static final URI SEND_OTP_URI = URI.create("https://control.msg91.com/api/v5/otp");

    private final RelieverProperties properties;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .build();

    public Msg91OtpDeliveryService(RelieverProperties properties, ObjectMapper objectMapper) {
        this.properties = properties;
        this.objectMapper = objectMapper;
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

        String mobile = digitsOnly(phone);
        if (mobile.length() < 10) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_PHONE", "Invalid phone number for SMS");
        }

        try {
            Map<String, Object> payload = new HashMap<>();
            payload.put("template_id", msg91.templateId());
            payload.put("mobile", mobile);
            payload.put("otp", otp);
            payload.put("otp_length", otp.length());
            if (!isBlank(msg91.senderId())) {
                payload.put("sender", msg91.senderId());
            }

            String body = objectMapper.writeValueAsString(payload);
            HttpRequest request = HttpRequest.newBuilder(SEND_OTP_URI)
                    .timeout(Duration.ofSeconds(10))
                    .header("accept", "application/json")
                    .header("content-type", "application/json")
                    .header("authkey", msg91.authKey())
                    .POST(HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8))
                    .build();

            HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() < 200 || response.statusCode() >= 300) {
                log.warn("MSG91 OTP failed for {}: HTTP {} body={}", maskPhone(phone), response.statusCode(), truncate(response.body()));
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "MSG91_SEND_FAILED",
                        "Unable to send OTP right now. Please try again."
                );
            }

            JsonNode root = objectMapper.readTree(response.body() == null ? "{}" : response.body());
            String type = root.path("type").asText("");
            if ("error".equalsIgnoreCase(type)) {
                log.warn("MSG91 OTP rejected for {}: {}", maskPhone(phone), truncate(response.body()));
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "MSG91_SEND_FAILED",
                        "Unable to send OTP right now. Please try again."
                );
            }

            log.info("MSG91 OTP dispatched for {}", maskPhone(phone));
            return new OtpDeliveryResult(
                    "If the phone number is valid, an OTP has been sent.",
                    null,
                    OtpProvider.MSG91
            );
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            log.error("MSG91 OTP request error for {}: {}", maskPhone(phone), ex.getMessage());
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "MSG91_SEND_FAILED",
                    "Unable to send OTP right now. Please try again."
            );
        }
    }

    private static String digitsOnly(String phone) {
        return phone == null ? "" : phone.replaceAll("\\D", "");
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
