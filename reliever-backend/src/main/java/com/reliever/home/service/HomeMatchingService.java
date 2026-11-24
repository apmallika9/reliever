package com.reliever.home.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.GenderPreference;
import com.reliever.common.domain.HomeServiceType;
import com.reliever.common.domain.ShiftStatus;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.home.domain.HomeProfile;
import com.reliever.home.dto.HomeMatchingDtos.HomeRequestResponse;
import com.reliever.home.dto.HomeMatchingDtos.InviteWorkerRequest;
import com.reliever.home.dto.HomeMatchingDtos.InviteWorkerResponse;
import com.reliever.home.dto.HomeMatchingDtos.MatchingInsightsResponse;
import com.reliever.home.dto.HomeMatchingDtos.NearbyWorkerResponse;
import com.reliever.home.dto.HomeMatchingDtos.NearbyWorkersResponse;
import com.reliever.home.repository.HomeProfileRepository;
import com.reliever.matching.domain.ShiftInterest;
import com.reliever.matching.domain.ShiftInterest.InterestStatus;
import com.reliever.matching.repository.ShiftInterestRepository;
import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.matching.support.ShiftMatchingEstimator;
import com.reliever.notification.event.WorkerInvitedEvent;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.AvailabilityStatus;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import com.reliever.worker.support.WorkerBadges;
import com.reliever.worker.support.WorkerReliability;
import jakarta.validation.Valid;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.Set;
import java.util.UUID;
import java.util.function.Function;
import java.util.stream.Collectors;

@Service
public class HomeMatchingService {

    public enum NearbySort {
        ETA,
        RRI,
        DISTANCE
    }

    private final ShiftRepository shiftRepository;
    private final ShiftInterestRepository shiftInterestRepository;
    private final HomeProfileRepository homeProfileRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final UserRepository userRepository;
    private final ApplicationEventPublisher eventPublisher;

    public HomeMatchingService(
            ShiftRepository shiftRepository,
            ShiftInterestRepository shiftInterestRepository,
            HomeProfileRepository homeProfileRepository,
            WorkerProfileRepository workerProfileRepository,
            UserRepository userRepository,
            ApplicationEventPublisher eventPublisher
    ) {
        this.shiftRepository = shiftRepository;
        this.shiftInterestRepository = shiftInterestRepository;
        this.homeProfileRepository = homeProfileRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.userRepository = userRepository;
        this.eventPublisher = eventPublisher;
    }

    @Transactional(readOnly = true)
    public MatchingInsightsResponse getInsights() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        List<Shift> shifts = shiftRepository.findByHomeIdOrderByCreatedAtDesc(home.getId());

        int verifiedOnline = 0;
        int homeWorkers = 0;
        int etaSum = 0;
        if (home.getLatitude() != null && home.getLongitude() != null) {
            Set<UUID> verifiedIds = userRepository.findAll().stream()
                    .filter(User::isVerified)
                    .map(User::getId)
                    .collect(Collectors.toSet());
            for (WorkerProfile worker : workerProfileRepository.findAll()) {
                if (!isAvailableNearby(worker, home)) {
                    continue;
                }
                Set<HomeServiceType> homeCats = ShiftMatchCriteria.decodeHomeCategories(
                        worker.getPreferredHomeCategories());
                if (homeCats.isEmpty()) {
                    continue;
                }
                homeWorkers++;
                if (verifiedIds.contains(worker.getUserId())) {
                    verifiedOnline++;
                }
                Double distance = ShiftMatchCriteria.distanceKm(
                        worker.getLatitude(),
                        worker.getLongitude(),
                        home.getLatitude(),
                        home.getLongitude()
                );
                if (distance != null) {
                    etaSum += ShiftMatchingEstimator.estimateArrivalMinutes(distance, ShiftStatus.ASSIGNED);
                }
            }
        }

        Integer averageArrival = homeWorkers > 0 ? Math.max(1, etaSum / homeWorkers) : null;
        NearbyInviteInsight invite = computeNearbyInviteInsight(shifts);
        return new MatchingInsightsResponse(
                verifiedOnline,
                null,
                averageArrival,
                homeWorkers,
                null,
                null,
                invite.active(),
                invite.pendingCount(),
                invite.declinedCount(),
                invite.workerName()
        );
    }

    @Transactional(readOnly = true)
    public NearbyWorkersResponse listNearbyWorkers(String sortRaw) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        NearbySort sort = parseSort(sortRaw);

        if (home.getLatitude() == null || home.getLongitude() == null) {
            return new NearbyWorkersResponse(List.of(), sort.name());
        }

        Set<UUID> verifiedIds = userRepository.findAll().stream()
                .filter(User::isVerified)
                .map(User::getId)
                .collect(Collectors.toSet());
        Map<UUID, User> users = userRepository.findAll().stream()
                .collect(Collectors.toMap(User::getId, Function.identity()));

        Map<UUID, UUID> pendingInviteByWorker = pendingInviteShiftIds(home.getId());
        Set<UUID> declinedInviteWorkers = declinedInviteWorkerIds(home.getId(), pendingInviteByWorker.keySet());

        List<NearbyWorkerResponse> workers = new ArrayList<>();
        for (WorkerProfile profile : workerProfileRepository.findAll()) {
            if (!isAvailableNearby(profile, home)) {
                continue;
            }
            Set<HomeServiceType> homeCats = ShiftMatchCriteria.decodeHomeCategories(
                    profile.getPreferredHomeCategories());
            // v1: explicit home opt-in only
            if (homeCats.isEmpty()) {
                continue;
            }

            Double distance = ShiftMatchCriteria.distanceKm(
                    profile.getLatitude(),
                    profile.getLongitude(),
                    home.getLatitude(),
                    home.getLongitude()
            );
            if (distance == null) {
                continue;
            }

            User user = users.get(profile.getUserId());
            String name = user == null || user.getFullName() == null || user.getFullName().isBlank()
                    ? "Worker"
                    : user.getFullName();
            int eta = ShiftMatchingEstimator.estimateArrivalMinutes(distance, ShiftStatus.ASSIGNED);
            double rating = profile.getRatingAvg() == null ? 0.0 : profile.getRatingAvg().doubleValue();
            int completed = profile.getCompletedShifts();
            int reliability = WorkerReliability.estimatePercent(rating, completed);
            UUID inviteShiftId = pendingInviteByWorker.get(profile.getUserId());
            boolean inviteDeclined = declinedInviteWorkers.contains(profile.getUserId());
            boolean verified = verifiedIds.contains(profile.getUserId());

            workers.add(new NearbyWorkerResponse(
                    profile.getUserId(),
                    name,
                    homeCats.stream().findFirst().map(HomeMatchingService::labelFor).orElse("Home help"),
                    skillsSummary(profile),
                    Math.round(distance * 10.0) / 10.0,
                    eta,
                    rating,
                    completed,
                    reliability,
                    verified,
                    true,
                    WorkerBadges.compute(rating, completed, verified),
                    new ArrayList<>(homeCats),
                    inviteShiftId != null,
                    inviteShiftId,
                    inviteDeclined
            ));
        }

        Comparator<NearbyWorkerResponse> secondary = switch (sort) {
            case RRI -> Comparator.comparingInt(NearbyWorkerResponse::reliabilityPercent).reversed();
            case DISTANCE -> Comparator.comparingDouble(NearbyWorkerResponse::distanceKm);
            case ETA -> Comparator.comparingInt(NearbyWorkerResponse::etaMinutes);
        };
        workers.sort(secondary);
        return new NearbyWorkersResponse(workers, sort.name());
    }

    @Transactional
    public InviteWorkerResponse inviteWorker(@Valid InviteWorkerRequest request) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());

        if (request.workerId() == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_REQUIRED", "Worker is required");
        }
        if (request.payInr() < 1) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_PAY", "Hourly pay must be at least 1");
        }
        if (request.shiftDate() == null || request.startTime() == null || request.endTime() == null) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME", "Shift date and times are required");
        }
        if (!request.endTime().isAfter(request.startTime())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_TIME_RANGE", "End time must be after start time");
        }
        LocalDateTime start = LocalDateTime.of(request.shiftDate(), request.startTime());
        if (!start.isAfter(LocalDateTime.now())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_START_TIME", "Start time must be after the current time");
        }

        WorkerProfile profile = workerProfileRepository.findById(request.workerId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "WORKER_NOT_FOUND", "Worker not found"));
        Set<HomeServiceType> homeCats = ShiftMatchCriteria.decodeHomeCategories(profile.getPreferredHomeCategories());
        if (!homeCats.contains(request.serviceType())) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_NOT_HOME_MATCH",
                    "Worker has not opted into this home service");
        }
        if (!isAvailableNearby(profile, home)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "WORKER_NOT_NEARBY", "Worker is not available nearby");
        }

        User worker = userRepository.findById(request.workerId())
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "WORKER_NOT_FOUND", "Worker not found"));

        String notes = request.notes() == null ? "" : request.notes().trim();
        String roleTitle = labelFor(request.serviceType());
        if (roleTitle.length() > 120) {
            roleTitle = roleTitle.substring(0, 120);
        }

        Shift shift = shiftRepository.save(Shift.forHome(
                home.getId(),
                request.serviceType(),
                roleTitle,
                request.shiftDate(),
                request.startTime(),
                request.endTime(),
                request.payInr(),
                notes.isBlank() ? profile.getSkills() : notes
        ));

        ShiftInterest existing = shiftInterestRepository
                .findByShiftIdAndWorkerId(shift.getId(), worker.getId())
                .orElse(null);
        if (existing == null) {
            shiftInterestRepository.save(ShiftInterest.businessInvite(shift.getId(), worker.getId()));
        }

        eventPublisher.publishEvent(new WorkerInvitedEvent(shift.getId(), worker.getId()));

        long hours = Math.max(1, java.time.Duration.between(
                LocalDateTime.of(shift.getShiftDate(), shift.getStartTime()),
                LocalDateTime.of(shift.getShiftDate(), shift.getEndTime())
        ).toHours());

        return new InviteWorkerResponse(
                shift.getId(),
                worker.getId(),
                worker.getFullName(),
                home.getDisplayName() + " has invited " + worker.getFullName()
                        + " for " + roleTitle.toLowerCase(Locale.ROOT) + " (" + hours + "h)."
        );
    }

    @Transactional
    public void cancelInvite(UUID shiftId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        Shift shift = shiftRepository.findById(shiftId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Shift not found"));
        if (shift.getHomeId() == null || !shift.getHomeId().equals(home.getId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "SHIFT_FORBIDDEN", "Shift does not belong to this home");
        }
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVITE_NOT_CANCELLABLE", "Invite can no longer be cancelled");
        }

        ShiftInterest interest = shiftInterestRepository
                .findByShiftIdAndStatusOrderByCreatedAtAsc(shiftId, InterestStatus.INVITED)
                .stream()
                .filter(ShiftInterest::isBusinessInvited)
                .findFirst()
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "INVITE_NOT_FOUND", "Invite not found"));
        interest.withdraw();
        shift.cancel();
    }

    @Transactional(readOnly = true)
    public List<HomeRequestResponse> listRequests() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        return shiftRepository.findByHomeIdOrderByCreatedAtDesc(home.getId()).stream()
                .map(this::toRequestResponse)
                .toList();
    }

    @Transactional(readOnly = true)
    public HomeRequestResponse getRequest(UUID requestId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        Shift shift = shiftRepository.findById(requestId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Request not found"));
        if (shift.getHomeId() == null || !shift.getHomeId().equals(home.getId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "SHIFT_FORBIDDEN", "Request does not belong to this home");
        }
        return toRequestResponse(shift);
    }

    @Transactional
    public void deleteRequest(UUID requestId) {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());
        Shift shift = shiftRepository.findById(requestId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "SHIFT_NOT_FOUND", "Request not found"));
        if (shift.getHomeId() == null || !shift.getHomeId().equals(home.getId())) {
            throw new ApiException(HttpStatus.FORBIDDEN, "SHIFT_FORBIDDEN", "Request does not belong to this home");
        }
        if (shift.getStatus() != ShiftStatus.MATCHING && shift.getStatus() != ShiftStatus.POSTED) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "SHIFT_NOT_DELETABLE",
                    "Only open requests can be deleted"
            );
        }
        shift.cancel();
    }

    /**
     * Stop the current nearby invite round: cancel pending invites and clear Declined markers
     * so workers can be requested again.
     */
    @Transactional
    public void cancelEntireRequest() {
        AuthenticatedUser owner = SecurityUtils.requireUser();
        HomeProfile home = requireHome(owner.userId());

        List<Shift> shifts = shiftRepository.findByHomeIdOrderByCreatedAtDesc(home.getId());
        if (shifts.isEmpty()) {
            return;
        }
        List<UUID> shiftIds = shifts.stream().map(Shift::getId).toList();
        List<ShiftInterest> invites =
                shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds);
        if (invites.isEmpty()) {
            return;
        }

        Map<UUID, Shift> byId = shifts.stream()
                .collect(Collectors.toMap(Shift::getId, Function.identity()));

        for (ShiftInterest interest : invites) {
            Shift shift = byId.get(interest.getShiftId());
            if (interest.getStatus() == InterestStatus.INVITED
                    && shift != null
                    && (shift.getStatus() == ShiftStatus.MATCHING || shift.getStatus() == ShiftStatus.POSTED)) {
                interest.withdraw();
                shift.cancel();
            }
            interest.clearFromNearby();
        }
    }

    private HomeRequestResponse toRequestResponse(Shift shift) {
        String assignedName = null;
        if (shift.getAssignedWorkerId() != null) {
            assignedName = userRepository.findById(shift.getAssignedWorkerId())
                    .map(User::getFullName)
                    .orElse(null);
        }

        List<ShiftInterest> homeInvites = shiftInterestRepository
                .findByBusinessInvitedTrueAndShiftIdIn(List.of(shift.getId()));
        boolean homeInvite = !homeInvites.isEmpty();
        String invitedWorkerName = null;
        if (homeInvite) {
            UUID invitedWorkerId = homeInvites.stream()
                    .filter(interest -> interest.getStatus() == InterestStatus.INVITED)
                    .map(ShiftInterest::getWorkerId)
                    .findFirst()
                    .orElseGet(() -> homeInvites.get(0).getWorkerId());
            invitedWorkerName = userRepository.findById(invitedWorkerId)
                    .map(User::getFullName)
                    .orElse(null);
        }

        return new HomeRequestResponse(
                shift.getId(),
                shift.getHomeServiceType(),
                shift.getRoleTitle(),
                shift.getShiftDate(),
                shift.getStartTime(),
                shift.getEndTime(),
                shift.getPayInr(),
                shift.getStatus(),
                shift.getAssignedWorkerId(),
                assignedName,
                homeInvite,
                invitedWorkerName
        );
    }

    private NearbyInviteInsight computeNearbyInviteInsight(List<Shift> shifts) {
        if (shifts.isEmpty()) {
            return NearbyInviteInsight.EMPTY;
        }
        List<UUID> shiftIds = shifts.stream().map(Shift::getId).toList();
        List<ShiftInterest> invites =
                shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds);
        if (invites.isEmpty()) {
            return NearbyInviteInsight.EMPTY;
        }

        Map<UUID, Shift> byId = shifts.stream()
                .collect(Collectors.toMap(Shift::getId, Function.identity(), (a, b) -> a));

        int pending = 0;
        UUID pendingWorkerId = null;
        Set<UUID> pendingWorkerIds = new HashSet<>();

        for (ShiftInterest invite : invites) {
            Shift shift = byId.get(invite.getShiftId());
            if (invite.getStatus() == InterestStatus.INVITED
                    && shift != null
                    && (shift.getStatus() == ShiftStatus.MATCHING || shift.getStatus() == ShiftStatus.POSTED)) {
                pending++;
                pendingWorkerIds.add(invite.getWorkerId());
                if (pendingWorkerId == null) {
                    pendingWorkerId = invite.getWorkerId();
                }
            }
        }

        int declinedVisible = 0;
        for (ShiftInterest invite : invites) {
            if (invite.getStatus() == InterestStatus.WITHDRAWN
                    && !pendingWorkerIds.contains(invite.getWorkerId())) {
                declinedVisible++;
            }
        }

        String workerName = null;
        if (pendingWorkerId != null) {
            workerName = userRepository.findById(pendingWorkerId).map(User::getFullName).orElse(null);
        }

        return new NearbyInviteInsight(pending > 0 || declinedVisible > 0, pending, declinedVisible, workerName);
    }

    private Map<UUID, UUID> pendingInviteShiftIds(UUID homeId) {
        List<UUID> openShiftIds = shiftRepository.findByHomeIdOrderByCreatedAtDesc(homeId).stream()
                .filter(shift -> shift.getStatus() == ShiftStatus.MATCHING
                        || shift.getStatus() == ShiftStatus.POSTED)
                .map(Shift::getId)
                .toList();
        if (openShiftIds.isEmpty()) {
            return Map.of();
        }
        Map<UUID, UUID> pending = new HashMap<>();
        for (ShiftInterest interest : shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(openShiftIds)) {
            if (interest.getStatus() == InterestStatus.INVITED) {
                pending.putIfAbsent(interest.getWorkerId(), interest.getShiftId());
            }
        }
        return pending;
    }

    private Set<UUID> declinedInviteWorkerIds(UUID homeId, Set<UUID> pendingWorkerIds) {
        List<UUID> shiftIds = shiftRepository.findByHomeIdOrderByCreatedAtDesc(homeId).stream()
                .map(Shift::getId)
                .toList();
        if (shiftIds.isEmpty()) {
            return Set.of();
        }
        Set<UUID> declined = new HashSet<>();
        for (ShiftInterest interest : shiftInterestRepository.findByBusinessInvitedTrueAndShiftIdIn(shiftIds)) {
            if (interest.getStatus() == InterestStatus.WITHDRAWN
                    && !pendingWorkerIds.contains(interest.getWorkerId())) {
                declined.add(interest.getWorkerId());
            }
        }
        return declined;
    }

    private HomeProfile requireHome(UUID userId) {
        return homeProfileRepository.findFirstByUserId(userId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "HOME_NOT_FOUND", "Home profile not found"));
    }

    private static NearbySort parseSort(String sortRaw) {
        if (sortRaw == null || sortRaw.isBlank()) {
            return NearbySort.ETA;
        }
        try {
            return NearbySort.valueOf(sortRaw.trim().toUpperCase(Locale.ROOT));
        } catch (IllegalArgumentException ex) {
            return NearbySort.ETA;
        }
    }

    private static String skillsSummary(WorkerProfile profile) {
        String skills = profile.getSkills() == null ? "" : profile.getSkills().trim();
        return skills.isBlank() ? "Skills not set" : skills;
    }

    private static String labelFor(HomeServiceType type) {
        return switch (type) {
            case COOKING -> "Cooking";
            case CLEANING -> "Cleaning";
            case ELDERLY_CARE -> "Elderly care";
            case CHILDCARE -> "Childcare";
            case ERRANDS -> "Errands";
            case PLUMBING -> "Plumbing";
            case ELECTRICIAN -> "Electrician";
            case APPLIANCE_REPAIR -> "Appliance repair";
            case PEST_CONTROL -> "Pest control";
            case LAUNDRY -> "Laundry";
            case GARDENING -> "Gardening";
            case SOLAR_REPAIR -> "Solar repair";
            case STOVE_REPAIR -> "Stove repair";
            case SOFA_CLEANING -> "Sofa cleaning";
            case CAR_CLEANING -> "Car cleaning";
            case SUMP_TANK_CLEANING -> "Sump & tank cleaning";
        };
    }

    private boolean isAvailableNearby(WorkerProfile worker, HomeProfile home) {
        if (worker.getAvailabilityStatus() == null
                || worker.getAvailabilityStatus() == AvailabilityStatus.UNAVAILABLE) {
            return false;
        }
        if (home.getLatitude() == null || home.getLongitude() == null) {
            return false;
        }
        Double distance = ShiftMatchCriteria.distanceKm(
                worker.getLatitude(),
                worker.getLongitude(),
                home.getLatitude(),
                home.getLongitude()
        );
        return distance != null && distance <= worker.getWorkRadiusKm();
    }

    private record NearbyInviteInsight(
            boolean active,
            int pendingCount,
            int declinedCount,
            String workerName
    ) {
        static final NearbyInviteInsight EMPTY = new NearbyInviteInsight(false, 0, 0, null);
    }
}
