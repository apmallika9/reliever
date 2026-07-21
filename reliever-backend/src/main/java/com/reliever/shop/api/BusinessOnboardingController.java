package com.reliever.shop.api;

import com.reliever.shop.dto.ShopDtos.OnboardingRequest;
import com.reliever.shop.dto.ShopDtos.ShopResponse;
import com.reliever.shop.dto.ShopDtos.UpdateShopRequest;
import com.reliever.shop.service.ShopService;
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

    private final ShopService shopService;

    public BusinessOnboardingController(ShopService shopService) {
        this.shopService = shopService;
    }

    @PostMapping("/onboarding")
    @ResponseStatus(HttpStatus.CREATED)
    public ShopResponse completeOnboarding(@Valid @RequestBody OnboardingRequest request) {
        return shopService.completeOnboarding(request);
    }

    @GetMapping("/shop")
    public ShopResponse getMyShop() {
        return shopService.getMyShop();
    }

    @PutMapping("/shop")
    public ShopResponse updateMyShop(@Valid @RequestBody UpdateShopRequest request) {
        return shopService.updateMyShop(request);
    }
}
