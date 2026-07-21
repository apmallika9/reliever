package com.reliever.notification.service;

import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.notification.domain.BusinessDeviceToken;
import com.reliever.notification.domain.WorkerDeviceToken.Platform;
import com.reliever.notification.dto.NotificationDtos.MessageResponse;
import com.reliever.notification.dto.NotificationDtos.RegisterDeviceTokenRequest;
import com.reliever.notification.dto.NotificationDtos.UnregisterDeviceTokenRequest;
import com.reliever.notification.repository.BusinessDeviceTokenRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
public class BusinessDeviceTokenService {

    private final BusinessDeviceTokenRepository repository;

    public BusinessDeviceTokenService(BusinessDeviceTokenRepository repository) {
        this.repository = repository;
    }

    @Transactional
    public MessageResponse register(RegisterDeviceTokenRequest request) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        String token = request.token().trim();
        if (token.isEmpty()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "TOKEN_REQUIRED", "token is required");
        }
        Platform platform = request.platform() == null ? Platform.ANDROID : request.platform();

        BusinessDeviceToken existing = repository.findByToken(token).orElse(null);
        if (existing == null) {
            repository.save(new BusinessDeviceToken(current.userId(), token, platform));
        } else {
            existing.reassign(current.userId(), platform);
        }
        return new MessageResponse("Device token registered");
    }

    @Transactional
    public MessageResponse unregister(UnregisterDeviceTokenRequest request) {
        AuthenticatedUser current = SecurityUtils.requireUser();
        String token = request.token().trim();
        repository.deleteByUserIdAndToken(current.userId(), token);
        return new MessageResponse("Device token removed");
    }
}
