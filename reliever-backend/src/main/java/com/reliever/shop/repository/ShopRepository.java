package com.reliever.shop.repository;

import com.reliever.shop.domain.Shop;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ShopRepository extends JpaRepository<Shop, UUID> {

    List<Shop> findByOwnerId(UUID ownerId);

    Optional<Shop> findFirstByOwnerId(UUID ownerId);

    boolean existsByOwnerId(UUID ownerId);
}
