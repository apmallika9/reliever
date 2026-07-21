package com.reliever.shift.domain;

import com.reliever.common.domain.AuditableEntity;
import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.ShiftStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.LocalDate;
import java.time.LocalTime;
import java.util.UUID;

@Entity
@Table(name = "shifts")
public class Shift extends AuditableEntity {

    @Id
    private UUID id;

    @Column(name = "shop_id", nullable = false)
    private UUID shopId;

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

    protected Shift() {
    }

    public Shift(
            UUID shopId,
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
        this.shopId = shopId;
        this.roleTitle = roleTitle;
        this.shiftDate = shiftDate;
        this.startTime = startTime;
        this.endTime = endTime;
        this.payInr = payInr;
        this.skillsRequired = skillsRequired;
        this.genderPreference = genderPreference;
        this.status = ShiftStatus.MATCHING;
        this.urgent = urgent;
    }

    public UUID getId() {
        return id;
    }

    public UUID getShopId() {
        return shopId;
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

    public void assignWorker(UUID workerId) {
        this.assignedWorkerId = workerId;
        this.status = ShiftStatus.ASSIGNED;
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
    }
}
