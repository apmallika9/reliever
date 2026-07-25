package com.reliever.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

import java.time.Duration;
import java.util.List;

@ConfigurationProperties(prefix = "reliever")
public record RelieverProperties(
        SecurityProperties security,
        CorsProperties cors,
        GoogleMapsProperties googleMaps,
        FcmProperties fcm,
        StorageProperties storage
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

    public record GoogleMapsProperties(
            String apiKey,
            String regionCodes,
            String languageCode,
            String placesBaseUrl,
            String geocodingBaseUrl
    ) {
        private static final String DEFAULT_PLACES_BASE = "https://places.googleapis.com";
        private static final String DEFAULT_GEOCODING_BASE = "https://maps.googleapis.com";

        public boolean isConfigured() {
            return apiKey != null && !apiKey.isBlank();
        }

        /** ISO-3166 alpha-2 region codes for Places Autocomplete (comma-separated in config). */
        public List<String> resolvedRegionCodes() {
            if (regionCodes == null || regionCodes.isBlank()) {
                return List.of("in");
            }
            return java.util.Arrays.stream(regionCodes.split(","))
                    .map(String::trim)
                    .filter(code -> !code.isEmpty())
                    .map(String::toLowerCase)
                    .toList();
        }

        public String resolvedLanguageCode() {
            if (languageCode == null || languageCode.isBlank()) {
                return "en";
            }
            return languageCode.trim();
        }

        public String resolvedPlacesBaseUrl() {
            return stripTrailingSlash(
                    placesBaseUrl == null || placesBaseUrl.isBlank() ? DEFAULT_PLACES_BASE : placesBaseUrl.trim()
            );
        }

        public String resolvedGeocodingBaseUrl() {
            return stripTrailingSlash(
                    geocodingBaseUrl == null || geocodingBaseUrl.isBlank()
                            ? DEFAULT_GEOCODING_BASE
                            : geocodingBaseUrl.trim()
            );
        }

        public String autocompleteUrl() {
            return resolvedPlacesBaseUrl() + "/v1/places:autocomplete";
        }

        public String placeDetailsUrl(String placeId) {
            return resolvedPlacesBaseUrl() + "/v1/places/" + placeId;
        }

        public String geocodeUrl() {
            return resolvedGeocodingBaseUrl() + "/maps/api/geocode/json";
        }

        private static String stripTrailingSlash(String url) {
            if (url.endsWith("/")) {
                return url.substring(0, url.length() - 1);
            }
            return url;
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

    /**
     * S3-compatible object storage (Cloudflare R2, AWS S3, MinIO, …). See ADR-0010.
     * Leave endpoint blank for AWS S3 defaults; set endpoint for R2/MinIO.
     */
    public record StorageProperties(
            String endpoint,
            String region,
            String bucket,
            String accessKey,
            String secretKey,
            String pathStyleAccess
    ) {
        public boolean isConfigured() {
            return bucket != null && !bucket.isBlank()
                    && accessKey != null && !accessKey.isBlank()
                    && secretKey != null && !secretKey.isBlank();
        }

        /** Null means use the SDK's AWS regional endpoint (real S3). */
        public String resolvedEndpoint() {
            if (endpoint == null || endpoint.isBlank()) {
                return null;
            }
            String value = endpoint.trim();
            return value.endsWith("/") ? value.substring(0, value.length() - 1) : value;
        }

        /**
         * Path-style is typical for R2/MinIO. Default true when a custom endpoint is set.
         */
        public boolean resolvedPathStyleAccess() {
            if (pathStyleAccess != null && !pathStyleAccess.isBlank()) {
                return Boolean.parseBoolean(pathStyleAccess.trim());
            }
            return resolvedEndpoint() != null;
        }
    }
}
