package com.reliever.notification.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.util.UUID;

@Entity
@Table(name = "business_device_tokens")
public class BusinessDeviceToken extends AuditableEntity {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(nullable = false, length = 512)
    private String token;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private WorkerDeviceToken.Platform platform;

    protected BusinessDeviceToken() {
    }

    public BusinessDeviceToken(UUID userId, String token, WorkerDeviceToken.Platform platform) {
        this.id = newId();
        this.userId = userId;
        this.token = token;
        this.platform = platform == null ? WorkerDeviceToken.Platform.ANDROID : platform;
    }

    public UUID getId() {
        return id;
    }

    public UUID getUserId() {
        return userId;
    }

    public String getToken() {
        return token;
    }

    public WorkerDeviceToken.Platform getPlatform() {
        return platform;
    }

    public void reassign(UUID userId, WorkerDeviceToken.Platform platform) {
        this.userId = userId;
        this.platform = platform == null ? WorkerDeviceToken.Platform.ANDROID : platform;
    }
}
