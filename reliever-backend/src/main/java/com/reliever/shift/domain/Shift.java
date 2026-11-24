package com.reliever.shift.domain;

import com.reliever.common.domain.AuditableEntity;
import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.PaymentStatus;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import org.springframework.http.HttpStatus;

import java.security.SecureRandom;
import java.time.Instant;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.time.LocalTime;
import java.util.UUID;

@Entity
@Table(name = "shifts")
public class Shift extends AuditableEntity {

    private static final SecureRandom OTP_RANDOM = new SecureRandom();
    private static final int LATE_GRACE_MINUTES = 15;

    @Id
    private UUID id;

    @Column(name = "business_id")
    private UUID businessId;

    @Column(name = "home_id")
    private UUID homeId;

    @Enumerated(EnumType.STRING)
    @Column(name = "home_service_type", length = 40)
    private com.reliever.common.domain.HomeServiceType homeServiceType;

    @Column(name = "role_title", nullable = false, length = 120)
    private String roleTitle;

    @Column(name = "shift_date", nullable = false)
    private LocalDate shiftDate;

    @Column(name = "start_time", nullable = false)
    private LocalTime startTime;

    @Column(name = "end_time", nullable = false)
    private LocalTime endTime;

    @Column(name = "pay_inr", nullable = false)
    private int payInr;

    @Column(name = "skills_required", length = 255)
    private String skillsRequired;

    @Enumerated(EnumType.STRING)
    @Column(name = "gender_preference", nullable = false, length = 20)
    private GenderPreference genderPreference;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private ShiftStatus status;

    @Column(name = "is_urgent", nullable = false)
    private boolean urgent;

    @Column(name = "assigned_worker_id")
    private UUID assignedWorkerId;

    /**
     * Business-shown attendance codes. Stored plaintext so Business can display them;
     * only the owning business (JWT OWNER) receives them in API responses. V1 accepts
     * this trade-off for short-lived 6-digit codes — encrypt-at-rest is a follow-up.
     */
    @Column(name = "start_otp", length = 6)
    private String startOtp;

    @Column(name = "end_otp", length = 6)
    private String endOtp;

    @Column(name = "start_otp_verified_at")
    private Instant startOtpVerifiedAt;

    @Column(name = "end_otp_verified_at")
    private Instant endOtpVerifiedAt;

    @Enumerated(EnumType.STRING)
    @Column(name = "payment_status", nullable = false, length = 20)
    private PaymentStatus paymentStatus = PaymentStatus.PENDING;

    @Column(name = "en_route_at")
    private Instant enRouteAt;

    @Column(name = "checked_in_at")
    private Instant checkedInAt;

    @Column(name = "completed_at")
    private Instant completedAt;

    @Column(name = "late_arrival", nullable = false)
    private boolean lateArrival;

    @Column(name = "worker_rating_stars")
    private Integer workerRatingStars;

    @Column(name = "business_rating_stars")
    private Integer businessRatingStars;

    protected Shift() {
    }

    public Shift(
            UUID businessId,
            String roleTitle,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired,
            GenderPreference genderPreference,
            boolean urgent
    ) {
        this.id = newId();
        this.businessId = businessId;
        this.roleTitle = roleTitle;
        this.shiftDate = shiftDate;
        this.startTime = startTime;
        this.endTime = endTime;
        this.payInr = payInr;
        this.skillsRequired = skillsRequired;
        this.genderPreference = genderPreference;
        this.status = ShiftStatus.MATCHING;
        this.urgent = urgent;
        this.paymentStatus = PaymentStatus.PENDING;
    }

    public static Shift forHome(
            UUID homeId,
            com.reliever.common.domain.HomeServiceType homeServiceType,
            String roleTitle,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired
    ) {
        Shift shift = new Shift(
                null,
                roleTitle,
                shiftDate,
                startTime,
                endTime,
                payInr,
                skillsRequired,
                GenderPreference.ANY,
                false
        );
        shift.homeId = homeId;
        shift.homeServiceType = homeServiceType;
        return shift;
    }

    public UUID getId() {
        return id;
    }

    public UUID getBusinessId() {
        return businessId;
    }

    public UUID getHomeId() {
        return homeId;
    }

    public com.reliever.common.domain.HomeServiceType getHomeServiceType() {
        return homeServiceType;
    }

    public boolean isHomeRequest() {
        return homeId != null;
    }

    public String getRoleTitle() {
        return roleTitle;
    }

    public LocalDate getShiftDate() {
        return shiftDate;
    }

    public LocalTime getStartTime() {
        return startTime;
    }

    public LocalTime getEndTime() {
        return endTime;
    }

    public int getPayInr() {
        return payInr;
    }

    public String getSkillsRequired() {
        return skillsRequired;
    }

    public GenderPreference getGenderPreference() {
        return genderPreference;
    }

    public ShiftStatus getStatus() {
        return status;
    }

    public void setStatus(ShiftStatus status) {
        this.status = status;
    }

    public boolean isUrgent() {
        return urgent;
    }

    public UUID getAssignedWorkerId() {
        return assignedWorkerId;
    }

    public String getStartOtp() {
        return startOtp;
    }

    public String getEndOtp() {
        return endOtp;
    }

    public Instant getStartOtpVerifiedAt() {
        return startOtpVerifiedAt;
    }

    public Instant getEndOtpVerifiedAt() {
        return endOtpVerifiedAt;
    }

    public PaymentStatus getPaymentStatus() {
        return paymentStatus;
    }

    public Instant getEnRouteAt() {
        return enRouteAt;
    }

    public Instant getCheckedInAt() {
        return checkedInAt;
    }

    public Instant getCompletedAt() {
        return completedAt;
    }

    public boolean isLateArrival() {
        return lateArrival;
    }

    public Integer getWorkerRatingStars() {
        return workerRatingStars;
    }

    public Integer getBusinessRatingStars() {
        return businessRatingStars;
    }

    public void assignWorker(UUID workerId) {
        this.assignedWorkerId = workerId;
        this.status = ShiftStatus.ASSIGNED;
        this.startOtp = generateOtp();
        this.endOtp = null;
        this.startOtpVerifiedAt = null;
        this.endOtpVerifiedAt = null;
        this.paymentStatus = PaymentStatus.PENDING;
        this.enRouteAt = null;
        this.checkedInAt = null;
        this.completedAt = null;
        this.lateArrival = false;
        this.workerRatingStars = null;
        this.businessRatingStars = null;
    }

    /** Backfill OTPs for shifts assigned before attendance codes existed. */
    public boolean ensureAttendanceOtps() {
        boolean changed = false;
        if (status == ShiftStatus.ASSIGNED || status == ShiftStatus.EN_ROUTE) {
            if (startOtp == null || startOtp.isBlank()) {
                this.startOtp = generateOtp();
                changed = true;
            }
        }
        if (status == ShiftStatus.CHECKED_IN) {
            if (endOtp == null || endOtp.isBlank()) {
                this.endOtp = generateOtp();
                changed = true;
            }
        }
        return changed;
    }

    public void markEnRoute() {
        if (status != ShiftStatus.ASSIGNED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_EN_ROUTEABLE", "Only assigned shifts can go en route");
        }
        this.status = ShiftStatus.EN_ROUTE;
        this.enRouteAt = Instant.now();
    }

    public void verifyStartOtp(String otp) {
        if (status != ShiftStatus.ASSIGNED && status != ShiftStatus.EN_ROUTE) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_STARTABLE", "Shift is not ready for start OTP");
        }
        if (startOtp == null || !startOtp.equals(otp)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_START_OTP", "Invalid start OTP");
        }
        Instant now = Instant.now();
        this.startOtpVerifiedAt = now;
        this.checkedInAt = now;
        this.status = ShiftStatus.CHECKED_IN;
        this.lateArrival = isLateNow();
        if (this.endOtp == null) {
            this.endOtp = generateOtp();
        }
    }

    public void verifyEndOtp(String otp) {
        if (status != ShiftStatus.CHECKED_IN) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_ENDABLE", "Shift is not in progress");
        }
        if (endOtp == null || !endOtp.equals(otp)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_END_OTP", "Invalid end OTP");
        }
        Instant now = Instant.now();
        this.endOtpVerifiedAt = now;
        this.completedAt = now;
        this.status = ShiftStatus.COMPLETED;
        this.paymentStatus = PaymentStatus.RELEASED;
    }

    public void rateWorker(int stars) {
        requireCompleted();
        if (workerRatingStars != null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "ALREADY_RATED", "Worker already rated for this shift");
        }
        this.workerRatingStars = stars;
    }

    public void rateBusiness(int stars) {
        requireCompleted();
        if (businessRatingStars != null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "ALREADY_RATED", "Business already rated for this shift");
        }
        this.businessRatingStars = stars;
    }

    public void updateDetails(
            String roleTitle,
            LocalDate shiftDate,
            LocalTime startTime,
            LocalTime endTime,
            int payInr,
            String skillsRequired,
            GenderPreference genderPreference,
            boolean urgent
    ) {
        this.roleTitle = roleTitle;
        this.shiftDate = shiftDate;
        this.startTime = startTime;
        this.endTime = endTime;
        this.payInr = payInr;
        this.skillsRequired = skillsRequired;
        this.genderPreference = genderPreference;
        this.urgent = urgent;
    }

    public void cancel() {
        this.status = ShiftStatus.CANCELLED;
        this.assignedWorkerId = null;
        this.startOtp = null;
        this.endOtp = null;
    }

    public void expire() {
        if (status != ShiftStatus.POSTED
                && status != ShiftStatus.MATCHING
                && status != ShiftStatus.ASSIGNED
                && status != ShiftStatus.EN_ROUTE
                && status != ShiftStatus.CHECKED_IN) {
            return;
        }
        this.status = ShiftStatus.EXPIRED;
        this.assignedWorkerId = null;
        this.startOtp = null;
        this.endOtp = null;
    }

    private void requireCompleted() {
        if (status != ShiftStatus.COMPLETED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_COMPLETED", "Shift must be completed first");
        }
    }

    private boolean isLateNow() {
        LocalDateTime scheduledStart = LocalDateTime.of(shiftDate, startTime);
        LocalDateTime graceDeadline = scheduledStart.plusMinutes(LATE_GRACE_MINUTES);
        return LocalDateTime.now().isAfter(graceDeadline);
    }

    private static String generateOtp() {
        int value = OTP_RANDOM.nextInt(1_000_000);
        return String.format("%06d", value);
    }
}
