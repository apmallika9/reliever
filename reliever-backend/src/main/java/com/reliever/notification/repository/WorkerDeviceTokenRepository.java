package com.reliever.notification.repository;

import com.reliever.notification.domain.WorkerDeviceToken;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface WorkerDeviceTokenRepository extends JpaRepository<WorkerDeviceToken, UUID> {

    Optional<WorkerDeviceToken> findByToken(String token);

    List<WorkerDeviceToken> findByUserIdIn(Collection<UUID> userIds);

    void deleteByUserIdAndToken(UUID userId, String token);

    void deleteByToken(String token);
}
