package com.reliever.shop.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.shop.domain.Shop;
import com.reliever.shop.dto.ShopDtos.OnboardingRequest;
import com.reliever.shop.dto.ShopDtos.ShopResponse;
import com.reliever.shop.dto.ShopDtos.UpdateShopRequest;
import com.reliever.shop.repository.ShopRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class ShopService {

    private final ShopRepository shopRepository;
    private final UserRepository userRepository;

    public ShopService(ShopRepository shopRepository, UserRepository userRepository) {
        this.shopRepository = shopRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public ShopResponse completeOnboarding(OnboardingRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));

        user.setFullName(request.ownerName());

        Shop shop = shopRepository.findFirstByOwnerId(user.getId()).orElse(null);
        if (shop == null) {
            shop = shopRepository.save(new Shop(
                    user.getId(),
                    request.shopName(),
                    request.shopType(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            ));
        } else {
            shop.updateDetails(
                    request.shopName(),
                    request.shopType(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            );
        }

        return toResponse(shop, user);
    }

    @Transactional(readOnly = true)
    public ShopResponse getMyShop() {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        Shop shop = shopRepository.findFirstByOwnerId(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHOP_NOT_FOUND", "Shop not found"));
        return toResponse(shop, user);
    }

    @Transactional
    public ShopResponse updateMyShop(UpdateShopRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        Shop shop = shopRepository.findFirstByOwnerId(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHOP_NOT_FOUND", "Shop not found"));

        user.setFullName(request.ownerName());
        shop.updateDetails(
                request.shopName(),
                request.shopType(),
                request.addressLine(),
                request.locality(),
                request.latitude(),
                request.longitude()
        );

        return toResponse(shop, user);
    }

    public Shop requireOwnedShop(java.util.UUID shopId, java.util.UUID ownerId) {
        Shop shop = shopRepository.findById(shopId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHOP_NOT_FOUND", "Shop not found"));
        if (!shop.getOwnerId().equals(ownerId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "SHOP_FORBIDDEN", "Shop access denied");
        }
        return shop;
    }

    private ShopResponse toResponse(Shop shop, User owner) {
        return new ShopResponse(
                shop.getId(),
                shop.getName(),
                shop.getShopType(),
                shop.getAddressLine(),
                shop.getLocality(),
                shop.getLatitude(),
                shop.getLongitude(),
                owner.getFullName(),
                owner.getPhone()
        );
    }
}
