package com.reliever.shop.domain;

import com.reliever.common.domain.AuditableEntity;
import com.reliever.common.domain.ShopType;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.util.UUID;

@Entity
@Table(name = "shops")
public class Shop extends AuditableEntity {

    @Id
    private UUID id;

    @Column(name = "owner_id", nullable = false)
    private UUID ownerId;

    @Column(nullable = false, length = 160)
    private String name;

    @Enumerated(EnumType.STRING)
    @Column(name = "shop_type", nullable = false, length = 40)
    private ShopType shopType;

    @Column(name = "address_line", nullable = false, length = 255)
    private String addressLine;

    @Column(nullable = false, length = 120)
    private String locality;

    private Double latitude;
    private Double longitude;

    protected Shop() {
    }

    public Shop(
            UUID ownerId,
            String name,
            ShopType shopType,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude
    ) {
        this.id = newId();
        this.ownerId = ownerId;
        this.name = name;
        this.shopType = shopType;
        this.addressLine = addressLine;
        this.locality = locality;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    public UUID getId() {
        return id;
    }

    public UUID getOwnerId() {
        return ownerId;
    }

    public String getName() {
        return name;
    }

    public ShopType getShopType() {
        return shopType;
    }

    public String getAddressLine() {
        return addressLine;
    }

    public String getLocality() {
        return locality;
    }

    public Double getLatitude() {
        return latitude;
    }

    public Double getLongitude() {
        return longitude;
    }

    public void updateDetails(
            String name,
            ShopType shopType,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude
    ) {
        this.name = name;
        this.shopType = shopType;
        this.addressLine = addressLine;
        this.locality = locality;
        this.latitude = latitude;
        this.longitude = longitude;
    }
}
