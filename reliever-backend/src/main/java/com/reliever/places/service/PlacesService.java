package com.reliever.places.service;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import com.reliever.places.dto.PlacesDtos.AutocompleteResponse;
import com.reliever.places.dto.PlacesDtos.PlaceDetailsResponse;
import com.reliever.places.dto.PlacesDtos.ReverseGeocodeResponse;
import com.reliever.places.dto.PlacesDtos.Suggestion;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;

import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.List;

/**
 * Server-side proxy for Google Places API (New).
 * Legacy Place Autocomplete / Details endpoints often return REQUEST_DENIED
 * when only Places API (New) is enabled on the GCP project.
 */
@Service
public class PlacesService {

    private static final String DETAILS_FIELD_MASK =
            "id,formattedAddress,shortFormattedAddress,location,addressComponents";

    private final RelieverProperties properties;
    private final ObjectMapper objectMapper;
    private final HttpClient httpClient = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(5))
            .build();

    public PlacesService(RelieverProperties properties, ObjectMapper objectMapper) {
        this.properties = properties;
        this.objectMapper = objectMapper;
    }

    public AutocompleteResponse autocomplete(String query) {
        if (properties.googleMaps() == null || !properties.googleMaps().isConfigured()) {
            return new AutocompleteResponse(false, List.of());
        }
        if (query == null || query.trim().length() < 2) {
            return new AutocompleteResponse(true, List.of());
        }

        try {
            ObjectNode body = objectMapper.createObjectNode();
            body.put("input", query.trim());
            ArrayNode regions = body.putArray("includedRegionCodes");
            for (String region : properties.googleMaps().resolvedRegionCodes()) {
                regions.add(region);
            }
            body.put("languageCode", properties.googleMaps().resolvedLanguageCode());

            JsonNode root = postJson(properties.googleMaps().autocompleteUrl(), body.toString());

            List<Suggestion> suggestions = new ArrayList<>();
            for (JsonNode suggestion : root.path("suggestions")) {
                JsonNode prediction = suggestion.path("placePrediction");
                if (prediction.isMissingNode() || prediction.isNull()) {
                    continue;
                }
                String placeId = prediction.path("placeId").asText(null);
                if (placeId == null || placeId.isBlank()) {
                    continue;
                }
                String description = prediction.path("text").path("text").asText("");
                JsonNode structured = prediction.path("structuredFormat");
                String mainText = structured.path("mainText").path("text").asText(description);
                String secondaryText = structured.path("secondaryText").path("text").asText("");
                suggestions.add(new Suggestion(placeId, description, mainText, secondaryText));
            }
            return new AutocompleteResponse(true, suggestions);
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "PLACES_UNAVAILABLE",
                    "Unable to search places right now"
            );
        }
    }

    public PlaceDetailsResponse details(String placeId) {
        if (properties.googleMaps() == null || !properties.googleMaps().isConfigured()) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "PLACES_NOT_CONFIGURED",
                    "Google Maps API key is not configured"
            );
        }
        if (placeId == null || placeId.isBlank()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "PLACE_ID_REQUIRED", "placeId is required");
        }

        try {
            String id = placeId.trim();
            if (id.startsWith("places/")) {
                id = id.substring("places/".length());
            }
            String url = properties.googleMaps().placeDetailsUrl(encodePathSegment(id));
            JsonNode result = getJson(url, DETAILS_FIELD_MASK);

            String formatted = result.path("formattedAddress").asText("");
            String shortFormatted = result.path("shortFormattedAddress").asText("");
            String locality = extractLocality(result.path("addressComponents"));
            JsonNode location = result.path("location");

            return new PlaceDetailsResponse(
                    result.path("id").asText(placeId),
                    formatted,
                    shortFormatted.isBlank() ? formatted : shortFormatted,
                    locality == null || locality.isBlank() ? "Locality" : locality,
                    location.path("latitude").isMissingNode() ? null : location.path("latitude").asDouble(),
                    location.path("longitude").isMissingNode() ? null : location.path("longitude").asDouble()
            );
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "PLACES_UNAVAILABLE",
                    "Unable to load place details"
            );
        }
    }

    /**
     * Reverse-geocode coordinates to a human-readable address (Geocoding API).
     * Enable Geocoding API on the same Google Cloud key used for Places.
     */
    public ReverseGeocodeResponse reverseGeocode(double latitude, double longitude) {
        if (properties.googleMaps() == null || !properties.googleMaps().isConfigured()) {
            return new ReverseGeocodeResponse(false, null, null);
        }
        try {
            String url = properties.googleMaps().geocodeUrl()
                    + "?latlng=" + latitude + "," + longitude
                    + "&key=" + encode(properties.googleMaps().apiKey());
            JsonNode root = getLegacyJson(url);
            String status = root.path("status").asText("");
            if ("REQUEST_DENIED".equals(status) || "INVALID_REQUEST".equals(status)) {
                String errorMessage = root.path("error_message").asText(status);
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "PLACES_DENIED",
                        "Reverse geocode denied — enable Geocoding API for this key. " + errorMessage
                );
            }
            if (!"OK".equals(status) && !"ZERO_RESULTS".equals(status)) {
                throw new ApiException(
                        HttpStatus.BAD_GATEWAY,
                        "PLACES_UNAVAILABLE",
                        "Reverse geocode failed (" + status + ")"
                );
            }
            JsonNode first = root.path("results").isArray() && root.path("results").size() > 0
                    ? root.path("results").get(0)
                    : null;
            if (first == null) {
                return new ReverseGeocodeResponse(true, null, null);
            }
            String formatted = first.path("formatted_address").asText("");
            String locality = extractLocalityLegacy(first.path("address_components"));
            return new ReverseGeocodeResponse(
                    true,
                    formatted.isBlank() ? null : formatted,
                    locality
            );
        } catch (ApiException ex) {
            throw ex;
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "PLACES_UNAVAILABLE",
                    "Unable to reverse geocode location"
            );
        }
    }

    private JsonNode getLegacyJson(String url) throws Exception {
        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofSeconds(8))
                .GET()
                .build();
        HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
        if (response.statusCode() >= 400) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "PLACES_UNAVAILABLE",
                    "Geocoding provider returned an error"
            );
        }
        return objectMapper.readTree(response.body() == null || response.body().isBlank()
                ? "{}"
                : response.body());
    }

    private static String extractLocalityLegacy(JsonNode components) {
        String locality = null;
        String sublocality = null;
        String admin2 = null;
        String admin1 = null;
        for (JsonNode component : components) {
            String longName = component.path("long_name").asText("");
            for (JsonNode type : component.path("types")) {
                String t = type.asText();
                if ("locality".equals(t)) {
                    locality = longName;
                } else if ("sublocality".equals(t) || "sublocality_level_1".equals(t)) {
                    sublocality = longName;
                } else if ("administrative_area_level_2".equals(t)) {
                    admin2 = longName;
                } else if ("administrative_area_level_1".equals(t)) {
                    admin1 = longName;
                }
            }
        }
        if (locality != null && !locality.isBlank()) {
            return locality;
        }
        if (sublocality != null && !sublocality.isBlank()) {
            return sublocality;
        }
        if (admin2 != null && !admin2.isBlank()) {
            return admin2;
        }
        return admin1;
    }

    private JsonNode postJson(String url, String jsonBody) throws Exception {
        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofSeconds(8))
                .header("Content-Type", "application/json")
                .header("X-Goog-Api-Key", properties.googleMaps().apiKey())
                .POST(HttpRequest.BodyPublishers.ofString(jsonBody))
                .build();
        return send(request);
    }

    private JsonNode getJson(String url, String fieldMask) throws Exception {
        HttpRequest request = HttpRequest.newBuilder()
                .uri(URI.create(url))
                .timeout(Duration.ofSeconds(8))
                .header("Content-Type", "application/json")
                .header("X-Goog-Api-Key", properties.googleMaps().apiKey())
                .header("X-Goog-FieldMask", fieldMask)
                .GET()
                .build();
        return send(request);
    }

    private JsonNode send(HttpRequest request) throws Exception {
        HttpResponse<String> response = httpClient.send(request, HttpResponse.BodyHandlers.ofString());
        JsonNode root = objectMapper.readTree(response.body() == null || response.body().isBlank()
                ? "{}"
                : response.body());
        if (response.statusCode() >= 400) {
            throw deniedOrUnavailable(root, response.statusCode());
        }
        if (root.has("error")) {
            throw deniedOrUnavailable(root, root.path("error").path("code").asInt(502));
        }
        return root;
    }

    private static ApiException deniedOrUnavailable(JsonNode root, int statusCode) {
        String message = root.path("error").path("message").asText("");
        String status = root.path("error").path("status").asText("");
        boolean denied = statusCode == 403
                || "PERMISSION_DENIED".equals(status)
                || "REQUEST_DENIED".equals(status);
        String detail = message.isBlank()
                ? ("Google Places returned " + (status.isBlank() ? String.valueOf(statusCode) : status))
                : message;
        if (denied) {
            return new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "PLACES_DENIED",
                    "Places was denied by Google — enable Places API (New) and billing for this key. "
                            + detail
            );
        }
        return new ApiException(
                HttpStatus.BAD_GATEWAY,
                "PLACES_UNAVAILABLE",
                "Places request failed: " + detail
        );
    }

    private static String extractLocality(JsonNode components) {
        String locality = null;
        String sublocality = null;
        String admin2 = null;
        String admin1 = null;
        for (JsonNode component : components) {
            String longName = component.path("longText").asText("");
            for (JsonNode type : component.path("types")) {
                String t = type.asText();
                if ("locality".equals(t)) {
                    locality = longName;
                } else if ("sublocality".equals(t) || "sublocality_level_1".equals(t)) {
                    sublocality = longName;
                } else if ("administrative_area_level_2".equals(t)) {
                    admin2 = longName;
                } else if ("administrative_area_level_1".equals(t)) {
                    admin1 = longName;
                }
            }
        }
        if (locality != null && !locality.isBlank()) {
            return locality;
        }
        if (sublocality != null && !sublocality.isBlank()) {
            return sublocality;
        }
        if (admin2 != null && !admin2.isBlank()) {
            return admin2;
        }
        return admin1;
    }

    private static String encodePathSegment(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8).replace("+", "%20");
    }

    private static String encode(String value) {
        return URLEncoder.encode(value, StandardCharsets.UTF_8);
    }
}
