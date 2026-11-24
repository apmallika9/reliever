package com.reliever.worker.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalTime;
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

    @Column(name = "preferred_home_categories", columnDefinition = "TEXT")
    private String preferredHomeCategories;

    @Enumerated(EnumType.STRING)
    @Column(length = 20)
    private WorkerGender gender;

    @Enumerated(EnumType.STRING)
    @Column(name = "availability_status", nullable = false, length = 20)
    private AvailabilityStatus availabilityStatus;

    @Column(name = "available_until")
    private LocalTime availableUntil;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private WorkerVehicle vehicle;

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

    @Column(name = "profile_photo_key", length = 512)
    private String profilePhotoKey;

    @Column(name = "profile_photo_content_type", length = 100)
    private String profilePhotoContentType;

    @Column(name = "profile_photo_uploaded_at")
    private Instant profilePhotoUploadedAt;

    @Column(name = "aadhaar_object_key", length = 512)
    private String aadhaarObjectKey;

    @Column(name = "aadhaar_content_type", length = 100)
    private String aadhaarContentType;

    @Column(name = "aadhaar_uploaded_at")
    private Instant aadhaarUploadedAt;

    @Enumerated(EnumType.STRING)
    @Column(name = "aadhaar_verification_status", nullable = false, length = 20)
    private AadhaarVerificationStatus aadhaarVerificationStatus;

    protected WorkerProfile() {
    }

    public WorkerProfile(UUID userId) {
        this.userId = userId;
        this.availabilityStatus = AvailabilityStatus.UNAVAILABLE;
        this.ratingAvg = BigDecimal.ZERO;
        this.completedShifts = 0;
        this.workRadiusKm = 5;
        this.gender = WorkerGender.UNSPECIFIED;
        this.vehicle = WorkerVehicle.BIKE;
        this.availableUntil = LocalTime.of(20, 0);
        this.aadhaarVerificationStatus = AadhaarVerificationStatus.NOT_SUBMITTED;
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

    public String getPreferredHomeCategories() {
        return preferredHomeCategories;
    }

    public WorkerGender getGender() {
        return gender;
    }

    public AvailabilityStatus getAvailabilityStatus() {
        return availabilityStatus;
    }

    public LocalTime getAvailableUntil() {
        return availableUntil;
    }

    public WorkerVehicle getVehicle() {
        return vehicle;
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

    public String getProfilePhotoKey() {
        return profilePhotoKey;
    }

    public String getProfilePhotoContentType() {
        return profilePhotoContentType;
    }

    public Instant getProfilePhotoUploadedAt() {
        return profilePhotoUploadedAt;
    }

    public String getAadhaarObjectKey() {
        return aadhaarObjectKey;
    }

    public String getAadhaarContentType() {
        return aadhaarContentType;
    }

    public Instant getAadhaarUploadedAt() {
        return aadhaarUploadedAt;
    }

    public AadhaarVerificationStatus getAadhaarVerificationStatus() {
        return aadhaarVerificationStatus == null
                ? AadhaarVerificationStatus.NOT_SUBMITTED
                : aadhaarVerificationStatus;
    }

    public void setProfilePhoto(String objectKey, String contentType) {
        this.profilePhotoKey = objectKey;
        this.profilePhotoContentType = contentType;
        this.profilePhotoUploadedAt = Instant.now();
    }

    public void clearProfilePhoto() {
        this.profilePhotoKey = null;
        this.profilePhotoContentType = null;
        this.profilePhotoUploadedAt = null;
    }

    public void setAadhaarDocument(String objectKey, String contentType) {
        this.aadhaarObjectKey = objectKey;
        this.aadhaarContentType = contentType;
        this.aadhaarUploadedAt = Instant.now();
        this.aadhaarVerificationStatus = AadhaarVerificationStatus.SUBMITTED;
    }

    public void recordCompletedShift() {
        this.completedShifts++;
    }

    public void applyEmployerRating(int stars) {
        double old = ratingAvg == null ? 0 : ratingAvg.doubleValue();
        int n = Math.max(1, completedShifts);
        double next = old <= 0 ? stars : ((old * (n - 1)) + stars) / n;
        this.ratingAvg = BigDecimal.valueOf(next).setScale(2, java.math.RoundingMode.HALF_UP);
    }

    public void updateProfile(
            String skills,
            String preferredCategories,
            String preferredHomeCategories,
            WorkerGender gender,
            AvailabilityStatus availabilityStatus,
            LocalTime availableUntil,
            WorkerVehicle vehicle,
            Double latitude,
            Double longitude,
            String locationLabel,
            int workRadiusKm
    ) {
        this.skills = skills;
        this.preferredCategories = preferredCategories;
        this.preferredHomeCategories = preferredHomeCategories;
        this.gender = gender == null ? WorkerGender.UNSPECIFIED : gender;
        this.availabilityStatus = availabilityStatus == null
                ? AvailabilityStatus.UNAVAILABLE
                : availabilityStatus;
        this.availableUntil = availableUntil;
        this.vehicle = vehicle == null ? WorkerVehicle.BIKE : vehicle;
        this.latitude = latitude;
        this.longitude = longitude;
        this.locationLabel = locationLabel == null || locationLabel.isBlank()
                ? null
                : locationLabel.trim();
        this.workRadiusKm = workRadiusKm > 0 ? workRadiusKm : 5;
    }
}
