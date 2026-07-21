package com.reliever.places.api;

import com.reliever.places.dto.PlacesDtos.AutocompleteResponse;
import com.reliever.places.dto.PlacesDtos.PlaceDetailsResponse;
import com.reliever.places.dto.PlacesDtos.ReverseGeocodeResponse;
import com.reliever.places.service.PlacesService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/places")
public class PlacesController {

    private final PlacesService placesService;

    public PlacesController(PlacesService placesService) {
        this.placesService = placesService;
    }

    @GetMapping("/autocomplete")
    public AutocompleteResponse autocomplete(@RequestParam("q") String query) {
        return placesService.autocomplete(query);
    }

    @GetMapping("/details")
    public PlaceDetailsResponse details(@RequestParam String placeId) {
        return placesService.details(placeId);
    }

    @GetMapping("/reverse")
    public ReverseGeocodeResponse reverse(
            @RequestParam double lat,
            @RequestParam double lng
    ) {
        return placesService.reverseGeocode(lat, lng);
    }
}
