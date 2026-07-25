package com.reliever.worker.api;

import com.reliever.common.domain.ShopType;
import com.reliever.worker.dto.WorkerDtos.JobCardResponse;
import com.reliever.worker.dto.WorkerDtos.JobDetailResponse;
import com.reliever.worker.dto.WorkerDtos.LiveAvailabilityResponse;
import com.reliever.worker.dto.WorkerDtos.MyShiftResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.dto.WorkerDtos.RateShopRequest;
import com.reliever.worker.dto.WorkerDtos.UpsertProfileRequest;
import com.reliever.worker.dto.WorkerDtos.VerifyOtpRequest;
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

    @GetMapping("/live-availability")
    public LiveAvailabilityResponse getLiveAvailability() {
        return workerService.getLiveAvailability();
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

    @PostMapping("/shifts/{shiftId}/en-route")
    public MyShiftResponse markEnRoute(@PathVariable UUID shiftId) {
        return workerService.markEnRoute(shiftId);
    }

    @PostMapping("/shifts/{shiftId}/verify-start-otp")
    public MyShiftResponse verifyStartOtp(
            @PathVariable UUID shiftId,
            @Valid @RequestBody VerifyOtpRequest request
    ) {
        return workerService.verifyStartOtp(shiftId, request);
    }

    @PostMapping("/shifts/{shiftId}/verify-end-otp")
    public MyShiftResponse verifyEndOtp(
            @PathVariable UUID shiftId,
            @Valid @RequestBody VerifyOtpRequest request
    ) {
        return workerService.verifyEndOtp(shiftId, request);
    }

    @PostMapping("/shifts/{shiftId}/rate-shop")
    public MyShiftResponse rateShop(
            @PathVariable UUID shiftId,
            @Valid @RequestBody RateShopRequest request
    ) {
        return workerService.rateShop(shiftId, request);
    }
}
