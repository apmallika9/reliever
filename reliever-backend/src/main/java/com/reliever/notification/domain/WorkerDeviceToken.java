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
@Table(name = "worker_device_tokens")
public class WorkerDeviceToken extends AuditableEntity {

    public enum Platform {
        ANDROID,
        IOS,
        WEB
    }

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false)
    private UUID userId;

    @Column(nullable = false, length = 512)
    private String token;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private Platform platform;

    protected WorkerDeviceToken() {
    }

    public WorkerDeviceToken(UUID userId, String token, Platform platform) {
        this.id = newId();
        this.userId = userId;
        this.token = token;
        this.platform = platform == null ? Platform.ANDROID : platform;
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

    public Platform getPlatform() {
        return platform;
    }

    public void reassign(UUID userId, Platform platform) {
        this.userId = userId;
        this.platform = platform == null ? Platform.ANDROID : platform;
    }
}
