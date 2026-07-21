package com.reliever.worker.api;

import com.reliever.common.domain.ShopType;
import com.reliever.worker.dto.WorkerDtos.JobCardResponse;
import com.reliever.worker.dto.WorkerDtos.JobDetailResponse;
import com.reliever.worker.dto.WorkerDtos.MyShiftResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.dto.WorkerDtos.UpsertProfileRequest;
import com.reliever.worker.service.WorkerService;
import jakarta.validation.Valid;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/worker")
public class WorkerController {

    private final WorkerService workerService;

    public WorkerController(WorkerService workerService) {
        this.workerService = workerService;
    }

    @GetMapping("/profile")
    public ProfileResponse getProfile() {
        return workerService.getProfile();
    }

    @PutMapping("/profile")
    public ProfileResponse upsertProfile(@Valid @RequestBody UpsertProfileRequest request) {
        return workerService.upsertProfile(request);
    }

    @GetMapping("/jobs")
    public List<JobCardResponse> listJobs(
            @RequestParam(required = false) ShopType category,
            @RequestParam(required = false) Integer maxDistanceKm,
            @RequestParam(required = false) Integer minPay,
            @RequestParam(required = false) Boolean urgentOnly
    ) {
        return workerService.listJobs(category, maxDistanceKm, minPay, urgentOnly);
    }

    @GetMapping("/jobs/{shiftId}")
    public JobDetailResponse getJob(@PathVariable UUID shiftId) {
        return workerService.getJob(shiftId);
    }

    @PostMapping("/jobs/{shiftId}/interest")
    public JobDetailResponse expressInterest(@PathVariable UUID shiftId) {
        return workerService.expressInterest(shiftId);
    }

    @DeleteMapping("/jobs/{shiftId}/interest")
    public JobDetailResponse withdrawInterest(@PathVariable UUID shiftId) {
        return workerService.withdrawInterest(shiftId);
    }

    @GetMapping("/shifts")
    public List<MyShiftResponse> listMyShifts() {
        return workerService.listMyShifts();
    }
}
