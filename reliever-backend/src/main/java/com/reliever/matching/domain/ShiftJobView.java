package com.reliever.matching.domain;

import com.reliever.common.domain.AuditableEntity;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.util.UUID;

@Entity
@Table(name = "shift_job_views")
public class ShiftJobView extends AuditableEntity {

    @Id
    private UUID id;

    @Column(name = "shift_id", nullable = false)
    private UUID shiftId;

    @Column(name = "worker_id", nullable = false)
    private UUID workerId;

    protected ShiftJobView() {
    }

    public ShiftJobView(UUID shiftId, UUID workerId) {
        this.id = newId();
        this.shiftId = shiftId;
        this.workerId = workerId;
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
}
