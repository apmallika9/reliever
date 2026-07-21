package com.reliever.worker.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.util.UUID;

@Entity
@Table(name = "worker_profiles")
public class WorkerProfile extends AuditableEntity {

    @Id
    @Column(name = "user_id")
    private UUID userId;

    @Column(columnDefinition = "TEXT")
    private String skills;

    @Column(name = "preferred_categories", columnDefinition = "TEXT")
    private String preferredCategories;

    @Enumerated(EnumType.STRING)
    @Column(length = 20)
    private WorkerGender gender;

    @Enumerated(EnumType.STRING)
    @Column(name = "availability_status", nullable = false, length = 20)
    private AvailabilityStatus availabilityStatus;

    @Column(name = "rating_avg", nullable = false, precision = 3, scale = 2)
    private BigDecimal ratingAvg;

    @Column(name = "completed_shifts", nullable = false)
    private int completedShifts;

    private Double latitude;

    private Double longitude;

    @Column(name = "location_label", length = 255)
    private String locationLabel;

    @Column(name = "work_radius_km", nullable = false)
    private int workRadiusKm;

    protected WorkerProfile() {
    }

    public WorkerProfile(UUID userId) {
        this.userId = userId;
        this.availabilityStatus = AvailabilityStatus.UNAVAILABLE;
        this.ratingAvg = BigDecimal.ZERO;
        this.completedShifts = 0;
        this.workRadiusKm = 5;
        this.gender = WorkerGender.UNSPECIFIED;
    }

    public UUID getUserId() {
        return userId;
    }

    public String getSkills() {
        return skills;
    }

    public String getPreferredCategories() {
        return preferredCategories;
    }

    public WorkerGender getGender() {
        return gender;
    }

    public AvailabilityStatus getAvailabilityStatus() {
        return availabilityStatus;
    }

    public BigDecimal getRatingAvg() {
        return ratingAvg;
    }

    public int getCompletedShifts() {
        return completedShifts;
    }

    public Double getLatitude() {
        return latitude;
    }

    public Double getLongitude() {
        return longitude;
    }

    public String getLocationLabel() {
        return locationLabel;
    }

    public int getWorkRadiusKm() {
        return workRadiusKm;
    }

    public void recordCompletedShift() {
        this.completedShifts++;
    }

    public void updateProfile(
            String skills,
            String preferredCategories,
            WorkerGender gender,
            AvailabilityStatus availabilityStatus,
            Double latitude,
            Double longitude,
            String locationLabel,
            int workRadiusKm
    ) {
        this.skills = skills;
        this.preferredCategories = preferredCategories;
        this.gender = gender == null ? WorkerGender.UNSPECIFIED : gender;
        this.availabilityStatus = availabilityStatus == null
                ? AvailabilityStatus.UNAVAILABLE
                : availabilityStatus;
        this.latitude = latitude;
        this.longitude = longitude;
        this.locationLabel = locationLabel == null || locationLabel.isBlank()
                ? null
                : locationLabel.trim();
        this.workRadiusKm = workRadiusKm > 0 ? workRadiusKm : 5;
    }
}
