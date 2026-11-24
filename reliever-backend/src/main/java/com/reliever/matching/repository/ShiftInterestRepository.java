package com.reliever.matching.repository;

import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface ShiftInterestRepository extends JpaRepository<ShiftInterest, UUID> {

    List<ShiftInterest> findByShiftIdAndStatusOrderByCreatedAtAsc(UUID shiftId, InterestStatus status);

    Optional<ShiftInterest> findByShiftIdAndWorkerId(UUID shiftId, UUID workerId);

    List<ShiftInterest> findByWorkerIdAndStatusOrderByCreatedAtDesc(UUID workerId, InterestStatus status);

    List<ShiftInterest> findByWorkerIdOrderByCreatedAtDesc(UUID workerId);

    List<ShiftInterest> findByShiftIdIn(List<UUID> shiftIds);

    List<ShiftInterest> findByBusinessInvitedTrueAndShiftIdIn(List<UUID> shiftIds);
}
