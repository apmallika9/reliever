package com.reliever.home.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.home.domain.HomeProfile;
import com.reliever.home.dto.HomeDtos.HomeProfileResponse;
import com.reliever.home.dto.HomeDtos.OnboardingRequest;
import com.reliever.home.dto.HomeDtos.UpdateHomeRequest;
import com.reliever.home.repository.HomeProfileRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class HomeProfileService {

    private final HomeProfileRepository homeProfileRepository;
    private final UserRepository userRepository;

    public HomeProfileService(HomeProfileRepository homeProfileRepository, UserRepository userRepository) {
        this.homeProfileRepository = homeProfileRepository;
        this.userRepository = userRepository;
    }

    @Transactional
    public HomeProfileResponse completeOnboarding(OnboardingRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));

        user.setFullName(request.fullName());

        HomeProfile home = homeProfileRepository.findFirstByUserId(user.getId()).orElse(null);
        if (home == null) {
            home = homeProfileRepository.save(new HomeProfile(
                    user.getId(),
                    request.displayName(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            ));
        } else {
            home.updateDetails(
                    request.displayName(),
                    request.addressLine(),
                    request.locality(),
                    request.latitude(),
                    request.longitude()
            );
        }

        return toResponse(home, user);
    }

    @Transactional(readOnly = true)
    public HomeProfileResponse getMyHome() {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        HomeProfile home = requireHome(currentUser.userId());
        return toResponse(home, user);
    }

    @Transactional
    public HomeProfileResponse updateMyHome(UpdateHomeRequest request) {
        AuthenticatedUser currentUser = SecurityUtils.requireUser();
        User user = userRepository.findById(currentUser.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "USER_NOT_FOUND", "User not found"));
        HomeProfile home = requireHome(currentUser.userId());

        user.setFullName(request.fullName());
        home.updateDetails(
                request.displayName(),
                request.addressLine(),
                request.locality(),
                request.latitude(),
                request.longitude()
        );

        return toResponse(home, user);
    }

    public HomeProfile requireHome(java.util.UUID userId) {
        return homeProfileRepository.findFirstByUserId(userId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "HOME_NOT_FOUND", "Home profile not found"));
    }

    private HomeProfileResponse toResponse(HomeProfile home, User owner) {
        return new HomeProfileResponse(
                home.getId(),
                home.getDisplayName(),
                home.getAddressLine(),
                home.getLocality(),
                home.getLatitude(),
                home.getLongitude(),
                owner.getFullName(),
                owner.getPhone()
        );
    }
}
