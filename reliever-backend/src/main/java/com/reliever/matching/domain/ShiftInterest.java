package com.reliever.matching.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.util.UUID;

@Entity
@Table(name = "shift_interests")
public class ShiftInterest extends AuditableEntity {

    public enum InterestStatus {
        INTERESTED,
        WITHDRAWN
    }

    @Id
    private UUID id;

    @Column(name = "shift_id", nullable = false)
    private UUID shiftId;

    @Column(name = "worker_id", nullable = false)
    private UUID workerId;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 20)
    private InterestStatus status;

    protected ShiftInterest() {
    }

    public ShiftInterest(UUID shiftId, UUID workerId) {
        this.id = newId();
        this.shiftId = shiftId;
        this.workerId = workerId;
        this.status = InterestStatus.INTERESTED;
    }

    public UUID getId() {
        return id;
    }

    public UUID getShiftId() {
        return shiftId;
    }

    public UUID getWorkerId() {
        return workerId;
    }

    public InterestStatus getStatus() {
        return status;
    }

    public void markInterested() {
        this.status = InterestStatus.INTERESTED;
    }

    public void withdraw() {
        this.status = InterestStatus.WITHDRAWN;
    }
}
