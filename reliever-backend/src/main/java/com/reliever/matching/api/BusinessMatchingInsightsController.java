package com.reliever.matching.api;

import com.reliever.matching.dto.MatchingInsightsDtos.InviteWorkerRequest;
import com.reliever.matching.dto.MatchingInsightsDtos.InviteWorkerResponse;
import com.reliever.matching.dto.MatchingInsightsDtos.MatchingInsightsResponse;
import com.reliever.matching.dto.MatchingInsightsDtos.NearbyWorkersResponse;
import com.reliever.matching.service.MatchingInsightsService;
import com.reliever.matching.service.WorkerInviteService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/business/matching-insights")
public class BusinessMatchingInsightsController {

    private final MatchingInsightsService matchingInsightsService;
    private final WorkerInviteService workerInviteService;

    public BusinessMatchingInsightsController(
            MatchingInsightsService matchingInsightsService,
            WorkerInviteService workerInviteService
    ) {
        this.matchingInsightsService = matchingInsightsService;
        this.workerInviteService = workerInviteService;
    }

    @GetMapping
    public MatchingInsightsResponse getInsights() {
        return matchingInsightsService.getInsights();
    }

    @GetMapping("/nearby-workers")
    public NearbyWorkersResponse listNearbyWorkers(
            @RequestParam(required = false, defaultValue = "ETA") String sort
    ) {
        return workerInviteService.listNearbyWorkers(sort);
    }

    @PostMapping("/invite")
    public InviteWorkerResponse inviteWorker(@Valid @RequestBody InviteWorkerRequest request) {
        return workerInviteService.inviteWorker(request);
    }

    @PostMapping("/invite/{shiftId}/cancel")
    public void cancelInvite(@PathVariable UUID shiftId) {
        workerInviteService.cancelInvite(shiftId);
    }

    @PostMapping("/invite/cancel-all")
    public void cancelEntireRequest() {
        workerInviteService.cancelEntireRequest();
    }
}
