package com.reliever.business.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.business.domain.Business;
import com.reliever.business.dto.BusinessDtos.BusinessResponse;
import com.reliever.business.dto.BusinessDtos.OnboardingRequest;
import com.reliever.business.dto.BusinessDtos.UpdateBusinessRequest;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BusinessService {

    private final BusinessRepository businessRepository;
    private final UserRepository userRepository;

    public BusinessService(BusinessRepository businessRepository, UserRepository userRepository) {
        this.businessRepository = businessRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public BusinessResponse completeOnboarding(OnboardingRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));

        user.setFullName(request.ownerName());

        Business business = businessRepository.findFirstByOwnerId(user.getId()).orElse(null);
        if (business == null) {
            business = businessRepository.save(new Business(
                    user.getId(),
                    request.businessName(),
                    request.businessType(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            ));
        } else {
            business.updateDetails(
                    request.businessName(),
                    request.businessType(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            );
        }

        return toResponse(business, user);
    }

    @Transactional(readOnly = true)
    public BusinessResponse getMyBusiness() {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        Business business = businessRepository.findFirstByOwnerId(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        return toResponse(business, user);
    }

    @Transactional
    public BusinessResponse updateMyBusiness(UpdateBusinessRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        Business business = businessRepository.findFirstByOwnerId(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));

        user.setFullName(request.ownerName());
        business.updateDetails(
                request.businessName(),
                request.businessType(),
                request.addressLine(),
                request.locality(),
                request.latitude(),
                request.longitude()
        );

        return toResponse(business, user);
    }

    public Business requireOwnedBusiness(java.util.UUID businessId, java.util.UUID ownerId) {
        Business business = businessRepository.findById(businessId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));
        if (!business.getOwnerId().equals(ownerId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "BUSINESS_FORBIDDEN", "Business access denied");
        }
        return business;
    }

    private BusinessResponse toResponse(Business business, User owner) {
        return new BusinessResponse(
                business.getId(),
                business.getName(),
                business.getBusinessType(),
                business.getAddressLine(),
                business.getLocality(),
                business.getLatitude(),
                business.getLongitude(),
                owner.getFullName(),
                owner.getPhone()
        );
    }
}
