package com.reliever.business.repository;

import com.reliever.business.domain.Business;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface BusinessRepository extends JpaRepository<Business, UUID> {

    List<Business> findByOwnerId(UUID ownerId);

    Optional<Business> findFirstByOwnerId(UUID ownerId);

    boolean existsByOwnerId(UUID ownerId);
}
