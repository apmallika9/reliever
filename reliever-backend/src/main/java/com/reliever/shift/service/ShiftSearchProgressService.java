package com.reliever.shift.service;

import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.repository.ShiftJobViewRepository;
import com.reliever.matching.support.ShiftMatchingEstimator;
import com.reliever.business.domain.Business;
import com.reliever.business.service.BusinessService;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.dto.ShiftDtos.SearchProgressResponse;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

@Service
public class ShiftSearchProgressService {

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final ShiftJobViewRepository shiftJobViewRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final BusinessService businessService;

    public ShiftSearchProgressService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            ShiftJobViewRepository shiftJobViewRepository,
            WorkerProfileRepository workerProfileRepository,
            BusinessService businessService
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.shiftJobViewRepository = shiftJobViewRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.businessService = businessService;
    }

    @Transactional(readOnly = true)
    public SearchProgressResponse getSearchProgress(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());

        List<WorkerProfile> workers = workerProfileRepository.findAll();
        int workersNotified = ShiftMatchingEstimator.countMatchingWorkers(workers, business, shift);
        int workersViewed = shiftJobViewRepository.countByShiftId(shiftId);
        int workersAccepted = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INTERESTED)
                .size();

        return new SearchProgressResponse(
                shift.getId(),
                shift.getRoleTitle(),
                shift.getStatus(),
                shift.isUrgent(),
                workersNotified,
                workersViewed,
                workersAccepted,
                isSearching(shift.getStatus())
        );
    }

    private boolean isSearching(ShiftStatus status) {
        return status == ShiftStatus.POSTED || status == ShiftStatus.MATCHING;
    }
}
