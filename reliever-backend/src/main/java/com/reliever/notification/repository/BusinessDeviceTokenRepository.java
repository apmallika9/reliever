package com.reliever.notification.repository;

import com.reliever.notification.domain.BusinessDeviceToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface BusinessDeviceTokenRepository extends JpaRepository<BusinessDeviceToken, UUID> {

    Optional<BusinessDeviceToken> findByToken(String token);

    List<BusinessDeviceToken> findByUserId(UUID userId);

    void deleteByUserIdAndToken(UUID userId, String token);

    void deleteByToken(String token);
}
