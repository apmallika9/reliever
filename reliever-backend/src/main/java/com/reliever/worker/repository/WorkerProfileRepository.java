package com.reliever.worker.repository;

import com.reliever.worker.domain.WorkerProfile;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.UUID;

public interface WorkerProfileRepository extends JpaRepository<WorkerProfile, UUID> {

    boolean existsByUserId(UUID userId);
}
