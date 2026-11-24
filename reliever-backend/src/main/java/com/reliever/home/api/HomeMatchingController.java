package com.reliever.home.api;

import com.reliever.home.dto.HomeMatchingDtos.InviteWorkerRequest;
import com.reliever.home.dto.HomeMatchingDtos.InviteWorkerResponse;
import com.reliever.home.dto.HomeMatchingDtos.MatchingInsightsResponse;
import com.reliever.home.dto.HomeMatchingDtos.NearbyWorkersResponse;
import com.reliever.home.service.HomeMatchingService;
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
@RequestMapping("/api/v1/home/matching-insights")
public class HomeMatchingController {

    private final HomeMatchingService homeMatchingService;

    public HomeMatchingController(HomeMatchingService homeMatchingService) {
        this.homeMatchingService = homeMatchingService;
    }

    @GetMapping
    public MatchingInsightsResponse getInsights() {
        return homeMatchingService.getInsights();
    }

    @GetMapping("/nearby-workers")
    public NearbyWorkersResponse listNearbyWorkers(
            @RequestParam(required = false, defaultValue = "ETA") String sort
    ) {
        return homeMatchingService.listNearbyWorkers(sort);
    }

    @PostMapping("/invite")
    public InviteWorkerResponse inviteWorker(@Valid @RequestBody InviteWorkerRequest request) {
        return homeMatchingService.inviteWorker(request);
    }

    @PostMapping("/invite/{shiftId}/cancel")
    public void cancelInvite(@PathVariable UUID shiftId) {
        homeMatchingService.cancelInvite(shiftId);
    }

    @PostMapping("/invite/cancel-all")
    public void cancelEntireRequest() {
        homeMatchingService.cancelEntireRequest();
    }
}
