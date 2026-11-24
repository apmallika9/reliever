package com.reliever.home.api;

import com.reliever.home.dto.HomeDtos.HomeProfileResponse;
import com.reliever.home.dto.HomeDtos.OnboardingRequest;
import com.reliever.home.dto.HomeDtos.UpdateHomeRequest;
import com.reliever.home.service.HomeProfileService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/home")
public class HomeProfileController {

    private final HomeProfileService homeProfileService;

    public HomeProfileController(HomeProfileService homeProfileService) {
        this.homeProfileService = homeProfileService;
    }

    @PostMapping("/onboarding")
    @ResponseStatus(HttpStatus.CREATED)
    public HomeProfileResponse completeOnboarding(@Valid @RequestBody OnboardingRequest request) {
        return homeProfileService.completeOnboarding(request);
    }

    @GetMapping("/profile")
    public HomeProfileResponse getMyHome() {
        return homeProfileService.getMyHome();
    }

    @PutMapping("/profile")
    public HomeProfileResponse updateMyHome(@Valid @RequestBody UpdateHomeRequest request) {
        return homeProfileService.updateMyHome(request);
    }
}
