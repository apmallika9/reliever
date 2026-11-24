package com.reliever.shift.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.PaymentStatus;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.matching.support.ShiftMatchingEstimator;
import com.reliever.business.domain.Business;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.business.service.BusinessService;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.dto.ShiftDtos.AssignWorkerRequest;
import com.reliever.shift.dto.ShiftDtos.CandidateListResponse;
import com.reliever.shift.dto.ShiftDtos.CandidateResponse;
import com.reliever.shift.dto.ShiftDtos.CreateShiftRequest;
import com.reliever.shift.dto.ShiftDtos.RateWorkerRequest;
import com.reliever.shift.dto.ShiftDtos.ShiftResponse;
import com.reliever.shift.dto.ShiftDtos.UpdateShiftRequest;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.notification.event.ShiftPostedEvent;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import com.reliever.worker.support.WorkerBadges;
import com.reliever.worker.support.WorkerReliability;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class ShiftService {

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final BusinessRepository businessRepository;
    private final BusinessService businessService;
    private final UserRepository userRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final ApplicationEventPublisher eventPublisher;

    public ShiftService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            BusinessRepository businessRepository,
            BusinessService businessService,
            UserRepository userRepository,
            WorkerProfileRepository workerProfileRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.businessRepository = businessRepository;
        this.businessService = businessService;
        this.userRepository = userRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.eventPublisher = eventPublisher;
    }

    @Transactional
    public ShiftResponse createShift(CreateShiftRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = businessRepository.findFirstByOwnerId(owner.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.BAD_REQUEST, "BUSINESS_REQUIRED", "Complete onboarding first"));

        if (!request.endTime().isAfter(request.startTime())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME_RANGE", "End time must be after start time");
        }
        validateStartInFuture(request.shiftDate(), request.startTime(), null);

        Shift shift = shiftRepository.save(new Shift(
                business.getId(),
                request.roleTitle(),
                request.shiftDate(),
                request.startTime(),
                request.endTime(),
                request.payInr(),
                request.skillsRequired(),
                request.genderPreference(),
                request.urgent()
        ));

        eventPublisher.publishEvent(new ShiftPostedEvent(shift.getId()));
        return toResponse(shift, business);
    }

    @Transactional
    public List<ShiftResponse> listMyShifts() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Business business = businessRepository.findFirstByOwnerId(owner.userId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "BUSINESS_NOT_FOUND", "Business not found"));

        List<WorkerProfile> workers = workerProfileRepository.findAll();
        return shiftRepository.findByBusinessIdOrderByCreatedAtDesc(business.getId()).stream()
                .map(shift -> toResponse(shift, business, workers))
                .toList();
    }

    @Transactional
    public ShiftResponse getShift(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());
        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());
        return toResponse(shift, business);
    }

    @Transactional(readOnly = true)
    public CandidateListResponse listCandidates(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());

        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_MATCHING", "Shift is not accepting candidates");
        }

        List<ShiftInterest> interests = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INTERESTED);

        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());

        Map<UUID, User> workers = userRepository.findAllById(
                interests.stream().map(ShiftInterest::getWorkerId).toList()
        ).stream().collect(Collectors.toMap(User::getId, Function.identity()));

        Map<UUID, WorkerProfile> profiles = workerProfileRepository.findAllById(
                interests.stream().map(ShiftInterest::getWorkerId).toList()
        ).stream().collect(Collectors.toMap(WorkerProfile::getUserId, Function.identity()));

        List<CandidateResponse> candidates = interests.stream()
                .map(interest -> {
                    User worker = workers.get(interest.getWorkerId());
                    WorkerProfile profile = profiles.get(interest.getWorkerId());
                    Double distanceKm = profile == null
                            ? null
                            : ShiftMatchCriteria.distanceKm(
                                    profile.getLatitude(),
                                    profile.getLongitude(),
                                    business.getLatitude(),
                                    business.getLongitude()
                            );
                    double rating = profile != null ? profile.getRatingAvg().doubleValue() : 0.0;
                    int completed = profile != null ? profile.getCompletedShifts() : 0;
                    boolean verified = worker != null && worker.isVerified();
                    return new CandidateResponse(
                            interest.getWorkerId(),
                            worker != null ? worker.getFullName() : "Worker",
                            rating,
                            completed,
                            distanceKm != null ? distanceKm : 0.0,
                            verified,
                            WorkerBadges.compute(rating, completed, verified),
                            WorkerReliability.estimatePercent(rating, completed)
                    );
                })
                .toList();

        return new CandidateListResponse(shiftId, candidates);
    }

    @Transactional
    public ShiftResponse assignWorker(UUID shiftId, AssignWorkerRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());
        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());

        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "SHIFT_NOT_ASSIGNABLE", "Shift cannot be assigned");
        }

        boolean interested = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INTERESTED)
                .stream()
                .anyMatch(i -> i.getWorkerId().equals(request.workerId()));

        if (!interested) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_NOT_INTERESTED", "Worker has not accepted this shift");
        }

        User worker = userRepository.findById(request.workerId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "WORKER_NOT_FOUND", "Worker not found"));

        shift.assignWorker(worker.getId());
        return toResponse(shift, business);
    }

    @Transactional
    public ShiftResponse rateWorker(UUID shiftId, RateWorkerRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());
        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());

        shift.rateWorker(request.stars());
        if (shift.getAssignedWorkerId() != null) {
            workerProfileRepository.findById(shift.getAssignedWorkerId())
                    .ifPresent(profile -> profile.applyEmployerRating(request.stars()));
        }
        return toResponse(shift, business);
    }

    @Transactional
    public ShiftResponse updateShift(UUID shiftId, UpdateShiftRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());
        Business business = businessService.requireOwnedBusiness(shift.getBusinessId(), owner.userId());

        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "SHIFT_NOT_EDITABLE",
                    "Only open shifts can be edited"
            );
        }

        if (!request.endTime().isAfter(request.startTime())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME_RANGE", "End time must be after start time");
        }
        validateStartInFuture(
                request.shiftDate(),
                request.startTime(),
                LocalDateTime.of(shift.getShiftDate(), shift.getStartTime())
        );

        shift.updateDetails(
                request.roleTitle(),
                request.shiftDate(),
                request.startTime(),
                request.endTime(),
                request.payInr(),
                request.skillsRequired(),
                request.genderPreference(),
                request.urgent()
        );

        return toResponse(shift, business);
    }

    @Transactional
    public void deleteShift(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        Shift shift = getOwnedShift(shiftId, owner.userId());

        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "SHIFT_NOT_DELETABLE",
                    "Only open shifts can be deleted"
            );
        }

        shift.cancel();
    }

    private void validateStartInFuture(
            java.time.LocalDate shiftDate,
            java.time.LocalTime startTime,
            LocalDateTime existingStart
    ) {
        LocalDateTime start = LocalDateTime.of(shiftDate, startTime);
        if (existingStart != null && start.equals(existingStart)) {
            return;
        }
        if (!start.isAfter(LocalDateTime.now())) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "INVALID_START_TIME",
                    "Start time must be after the current time"
            );
        }
    }

    private Shift getOwnedShift(UUID shiftId, UUID ownerId) {
        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        businessService.requireOwnedBusiness(shift.getBusinessId(), ownerId);
        return shift;
    }

    private ShiftResponse toResponse(Shift shift, Business business) {
        return toResponse(shift, business, workerProfileRepository.findAll());
    }

    private ShiftResponse toResponse(Shift shift, Business business, List<WorkerProfile> workers) {
        shift.ensureAttendanceOtps();

        int interestedCount = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shift.getId(), InterestStatus.INTERESTED)
                .size();

        String assignedName = null;
        WorkerProfile assignedWorker = null;
        if (shift.getAssignedWorkerId() != null) {
            assignedName = userRepository.findById(shift.getAssignedWorkerId())
                    .map(User::getFullName)
                    .orElse(null);
            assignedWorker = workers.stream()
                    .filter(profile -> shift.getAssignedWorkerId().equals(profile.getUserId()))
                    .findFirst()
                    .orElse(null);
        }

        Integer nearbyWorkerCount = null;
        Integer expectedMatchMinutes = null;
        Integer estimatedArrivalMinutes = null;

        if (shift.getStatus() == ShiftStatus.POSTED || shift.getStatus() == ShiftStatus.MATCHING) {
            nearbyWorkerCount = ShiftMatchingEstimator.countMatchingWorkers(workers, business, shift);
            expectedMatchMinutes = ShiftMatchingEstimator.estimateLikelyMatchMinutes(
                    nearbyWorkerCount,
                    interestedCount,
                    shift.isUrgent()
            );
        } else if (shift.getStatus() == ShiftStatus.ASSIGNED
                || shift.getStatus() == ShiftStatus.EN_ROUTE
                || shift.getStatus() == ShiftStatus.CHECKED_IN) {
            if (assignedWorker != null) {
                Double distanceKm = ShiftMatchCriteria.distanceKm(
                        assignedWorker.getLatitude(),
                        assignedWorker.getLongitude(),
                        business.getLatitude(),
                        business.getLongitude()
                );
                estimatedArrivalMinutes = ShiftMatchingEstimator.estimateArrivalMinutes(
                        distanceKm,
                        shift.getStatus()
                );
            }
        }

        String startOtp = null;
        String endOtp = null;
        if (shift.getStatus() == ShiftStatus.ASSIGNED || shift.getStatus() == ShiftStatus.EN_ROUTE) {
            startOtp = shift.getStartOtp();
        }
        if (shift.getStatus() == ShiftStatus.CHECKED_IN) {
            endOtp = shift.getEndOtp();
        }

        PaymentStatus paymentStatus = shift.getPaymentStatus() == null
                ? PaymentStatus.PENDING
                : shift.getPaymentStatus();

        List<ShiftInterest> businessInvites = shiftInterestRepository
                .findByBusinessInvitedTrueAndShiftIdIn(List.of(shift.getId()));
        boolean businessInvite = !businessInvites.isEmpty();
        String invitedWorkerName = null;
        if (businessInvite) {
            UUID invitedWorkerId = businessInvites.stream()
                    .filter(interest -> interest.getStatus() == InterestStatus.INVITED)
                    .map(ShiftInterest::getWorkerId)
                    .findFirst()
                    .orElseGet(() -> businessInvites.get(0).getWorkerId());
            invitedWorkerName = userRepository.findById(invitedWorkerId)
                    .map(User::getFullName)
                    .orElse(null);
        }

        return new ShiftResponse(
                shift.getId(),
                business.getId(),
                business.getName(),
                shift.getRoleTitle(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.getSkillsRequired(),
                shift.getGenderPreference(),
                shift.getStatus(),
                shift.isUrgent(),
                shift.getAssignedWorkerId(),
                assignedName,
                interestedCount,
                nearbyWorkerCount,
                expectedMatchMinutes,
                estimatedArrivalMinutes,
                startOtp,
                endOtp,
                paymentStatus,
                shift.isLateArrival(),
                shift.getWorkerRatingStars(),
                shift.getBusinessRatingStars(),
                businessInvite,
                invitedWorkerName
        );
    }
}
