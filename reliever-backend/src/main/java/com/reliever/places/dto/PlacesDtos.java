package com.reliever.places.dto;

import java.util.List;

public final class PlacesDtos {

    private PlacesDtos() {
    }

    public record AutocompleteResponse(
            boolean configured,
            List<Suggestion> suggestions
    ) {
    }

    public record Suggestion(
            String placeId,
            String description,
            String mainText,
            String secondaryText
    ) {
    }

    public record PlaceDetailsResponse(
            String placeId,
            String formattedAddress,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude
    ) {
    }

    public record ReverseGeocodeResponse(
            boolean configured,
            String formattedAddress,
            String locality
    ) {
    }
}
