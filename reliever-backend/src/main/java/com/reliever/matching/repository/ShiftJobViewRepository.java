package com.reliever.matching.repository;

import com.reliever.matching.domain.ShiftJobView;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface ShiftJobViewRepository extends JpaRepository<ShiftJobView, UUID> {

    int countByShiftId(UUID shiftId);

    boolean existsByShiftIdAndWorkerId(UUID shiftId, UUID workerId);
}
