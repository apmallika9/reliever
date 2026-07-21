package com.reliever.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;
import java.util.List;

@ConfigurationProperties(prefix = "reliever")
public record RelieverProperties(
        SecurityProperties security,
        CorsProperties cors,
        GoogleMapsProperties googleMaps,
        FcmProperties fcm
) {
    public record SecurityProperties(JwtProperties jwt, OtpProperties otp) {
    }

    public record JwtProperties(String secret, String issuer, Duration accessTokenTtl) {
    }

    public record OtpProperties(
            OtpProviderSetting provider,
            Duration ttl,
            int maxAttempts,
            boolean exposeInResponse,
            TwilioProperties twilio,
            Msg91Properties msg91
    ) {
    }

    public enum OtpProviderSetting {
        DEV_UI,
        TWILIO,
        MSG91
    }

    public record TwilioProperties(String accountSid, String authToken, String fromNumber) {
    }

    public record Msg91Properties(String authKey, String templateId, String senderId) {
    }

    public record CorsProperties(
            List<String> allowedOrigins,
            List<String> allowedOriginPatterns,
            List<String> allowedMethods,
            List<String> allowedHeaders,
            long maxAge
    ) {
    }

    public record GoogleMapsProperties(String apiKey) {
        public boolean isConfigured() {
            return apiKey != null && !apiKey.isBlank();
        }
    }

    /**
     * Firebase Cloud Messaging. Prefer a credentials file path locally;
     * use inline JSON in hosted environments. Either is enough to enable sends.
     */
    public record FcmProperties(String credentialsPath, String credentialsJson) {
        public boolean isConfigured() {
            return (credentialsPath != null && !credentialsPath.isBlank())
                    || (credentialsJson != null && !credentialsJson.isBlank());
        }
    }
}
