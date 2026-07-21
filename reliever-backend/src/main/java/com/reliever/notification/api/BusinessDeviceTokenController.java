package com.reliever.notification.api;

import com.reliever.notification.dto.NotificationDtos.MessageResponse;
import com.reliever.notification.dto.NotificationDtos.RegisterDeviceTokenRequest;
import com.reliever.notification.dto.NotificationDtos.UnregisterDeviceTokenRequest;
import com.reliever.notification.service.BusinessDeviceTokenService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/business/device-tokens")
public class BusinessDeviceTokenController {

    private final BusinessDeviceTokenService deviceTokenService;

    public BusinessDeviceTokenController(BusinessDeviceTokenService deviceTokenService) {
        this.deviceTokenService = deviceTokenService;
    }

    @PostMapping
    public MessageResponse register(@Valid @RequestBody RegisterDeviceTokenRequest request) {
        return deviceTokenService.register(request);
    }

    @DeleteMapping
    public MessageResponse unregister(@Valid @RequestBody UnregisterDeviceTokenRequest request) {
        return deviceTokenService.unregister(request);
    }
}
