package com.reliever.worker.api;

import com.reliever.common.domain.BusinessType;
import com.reliever.worker.dto.WorkerDtos.ConfirmUploadRequest;
import com.reliever.worker.dto.WorkerDtos.JobCardResponse;
import com.reliever.worker.dto.WorkerDtos.JobDetailResponse;
import com.reliever.worker.dto.WorkerDtos.LiveAvailabilityResponse;
import com.reliever.worker.dto.WorkerDtos.MyShiftResponse;
import com.reliever.worker.dto.WorkerDtos.PresignUploadRequest;
import com.reliever.worker.dto.WorkerDtos.PresignUploadResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.dto.WorkerDtos.RateBusinessRequest;
import com.reliever.worker.dto.WorkerDtos.UpsertProfileRequest;
import com.reliever.worker.dto.WorkerDtos.VerifyOtpRequest;
import com.reliever.worker.service.WorkerMediaService;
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
    private final WorkerMediaService workerMediaService;
    private final com.reliever.matching.service.WorkerInviteService workerInviteService;

    public WorkerController(
            WorkerService workerService,
            WorkerMediaService workerMediaService,
            com.reliever.matching.service.WorkerInviteService workerInviteService
    ) {
        this.workerService = workerService;
        this.workerMediaService = workerMediaService;
        this.workerInviteService = workerInviteService;
    }

    @GetMapping("/profile")
    public ProfileResponse getProfile() {
        return workerService.getProfile();
    }

    @PutMapping("/profile")
    public ProfileResponse upsertProfile(@Valid @RequestBody UpsertProfileRequest request) {
        return workerService.upsertProfile(request);
    }

    @PostMapping("/profile/photo/upload-url")
    public PresignUploadResponse createProfilePhotoUploadUrl(
            @Valid @RequestBody PresignUploadRequest request
    ) {
        return workerMediaService.createProfilePhotoUploadUrl(request);
    }

    @PostMapping("/profile/photo/confirm")
    public ProfileResponse confirmProfilePhoto(@Valid @RequestBody ConfirmUploadRequest request) {
        return workerMediaService.confirmProfilePhoto(request);
    }

    @DeleteMapping("/profile/photo")
    public ProfileResponse deleteProfilePhoto() {
        return workerMediaService.deleteProfilePhoto();
    }

    @PostMapping("/kyc/aadhaar/upload-url")
    public PresignUploadResponse createAadhaarUploadUrl(
            @Valid @RequestBody PresignUploadRequest request
    ) {
        return workerMediaService.createAadhaarUploadUrl(request);
    }

    @PostMapping("/kyc/aadhaar/confirm")
    public ProfileResponse confirmAadhaar(@Valid @RequestBody ConfirmUploadRequest request) {
        return workerMediaService.confirmAadhaar(request);
    }

    @GetMapping("/live-availability")
    public LiveAvailabilityResponse getLiveAvailability() {
        return workerService.getLiveAvailability();
    }

    @GetMapping("/jobs")
    public List<JobCardResponse> listJobs(
            @RequestParam(required = false) BusinessType category,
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

    @PostMapping("/jobs/{shiftId}/invite/accept")
    public JobDetailResponse acceptInvite(@PathVariable UUID shiftId) {
        workerInviteService.acceptInvite(shiftId);
        return workerService.getJob(shiftId);
    }

    @PostMapping("/jobs/{shiftId}/invite/decline")
    public JobDetailResponse declineInvite(@PathVariable UUID shiftId) {
        return workerService.declineJob(shiftId);
    }

    @PostMapping("/jobs/{shiftId}/decline")
    public JobDetailResponse declineJob(@PathVariable UUID shiftId) {
        return workerService.declineJob(shiftId);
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

    @PostMapping("/shifts/{shiftId}/rate-business")
    public MyShiftResponse rateBusiness(
            @PathVariable UUID shiftId,
            @Valid @RequestBody RateBusinessRequest request
    ) {
        return workerService.rateBusiness(shiftId, request);
    }
}
