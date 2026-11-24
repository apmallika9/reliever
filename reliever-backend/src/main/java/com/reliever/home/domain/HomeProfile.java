package com.reliever.home.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.util.UUID;

@Entity
@Table(name = "home_profiles")
public class HomeProfile extends AuditableEntity {

    @Id
    private UUID id;

    @Column(name = "user_id", nullable = false, unique = true)
    private UUID userId;

    @Column(name = "display_name", nullable = false, length = 160)
    private String displayName;

    @Column(name = "address_line", nullable = false, length = 255)
    private String addressLine;

    @Column(nullable = false, length = 120)
    private String locality;

    private Double latitude;
    private Double longitude;

    protected HomeProfile() {
    }

    public HomeProfile(
            UUID userId,
            String displayName,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude
    ) {
        this.id = newId();
        this.userId = userId;
        this.displayName = displayName;
        this.addressLine = addressLine;
        this.locality = locality;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    public UUID getId() {
        return id;
    }

    public UUID getUserId() {
        return userId;
    }

    public String getDisplayName() {
        return displayName;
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
            String displayName,
            String addressLine,
            String locality,
            Double latitude,
            Double longitude
    ) {
        this.displayName = displayName;
        this.addressLine = addressLine;
        this.locality = locality;
        this.latitude = latitude;
        this.longitude = longitude;
    }
}
