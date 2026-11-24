package com.reliever.shift.repository;

import com.reliever.common.domain.ShiftStatus;
import com.reliever.shift.domain.Shift;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface ShiftRepository extends JpaRepository<Shift, UUID> {

    List<Shift> findByBusinessIdOrderByCreatedAtDesc(UUID businessId);

    List<Shift> findByHomeIdOrderByCreatedAtDesc(UUID homeId);

    List<Shift> findByStatusInOrderByCreatedAtDesc(Collection<ShiftStatus> statuses);

    List<Shift> findByAssignedWorkerIdOrderByCreatedAtDesc(UUID workerId);
}
