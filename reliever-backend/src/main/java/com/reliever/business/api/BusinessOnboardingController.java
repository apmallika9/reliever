package com.reliever.business.api;

import com.reliever.business.dto.BusinessDtos.BusinessResponse;
import com.reliever.business.dto.BusinessDtos.OnboardingRequest;
import com.reliever.business.dto.BusinessDtos.UpdateBusinessRequest;
import com.reliever.business.service.BusinessService;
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
@RequestMapping("/api/v1/business")
public class BusinessOnboardingController {

    private final BusinessService businessService;

    public BusinessOnboardingController(BusinessService businessService) {
        this.businessService = businessService;
    }

    @PostMapping("/onboarding")
    @ResponseStatus(HttpStatus.CREATED)
    public BusinessResponse completeOnboarding(@Valid @RequestBody OnboardingRequest request) {
        return businessService.completeOnboarding(request);
    }

    /** Owner business profile. */
    @GetMapping("/profile")
    public BusinessResponse getMyBusiness() {
        return businessService.getMyBusiness();
    }

    @PutMapping("/profile")
    public BusinessResponse updateMyBusiness(@Valid @RequestBody UpdateBusinessRequest request) {
        return businessService.updateMyBusiness(request);
    }
}
