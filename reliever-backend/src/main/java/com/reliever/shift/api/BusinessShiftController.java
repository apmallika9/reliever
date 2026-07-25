package com.reliever.shift.api;

import com.reliever.shift.dto.ShiftDtos.AssignWorkerRequest;
import com.reliever.shift.dto.ShiftDtos.CandidateListResponse;
import com.reliever.shift.dto.ShiftDtos.CreateShiftRequest;
import com.reliever.shift.dto.ShiftDtos.RateWorkerRequest;
import com.reliever.shift.dto.ShiftDtos.SearchProgressResponse;
import com.reliever.shift.dto.ShiftDtos.ShiftResponse;
import com.reliever.shift.dto.ShiftDtos.UpdateShiftRequest;
import com.reliever.shift.service.ShiftSearchProgressService;
import com.reliever.shift.service.ShiftService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/business/shifts")
public class BusinessShiftController {

    private final ShiftService shiftService;
    private final ShiftSearchProgressService searchProgressService;

    public BusinessShiftController(
            ShiftService shiftService,
            ShiftSearchProgressService searchProgressService
    ) {
        this.shiftService = shiftService;
        this.searchProgressService = searchProgressService;
    }

    @GetMapping
    public List<ShiftResponse> listShifts() {
        return shiftService.listMyShifts();
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ShiftResponse createShift(@Valid @RequestBody CreateShiftRequest request) {
        return shiftService.createShift(request);
    }

    @GetMapping("/{shiftId}")
    public ShiftResponse getShift(@PathVariable UUID shiftId) {
        return shiftService.getShift(shiftId);
    }

    @GetMapping("/{shiftId}/candidates")
    public CandidateListResponse listCandidates(@PathVariable UUID shiftId) {
        return shiftService.listCandidates(shiftId);
    }

    @GetMapping("/{shiftId}/search-progress")
    public SearchProgressResponse getSearchProgress(@PathVariable UUID shiftId) {
        return searchProgressService.getSearchProgress(shiftId);
    }

    @PostMapping("/{shiftId}/assign")
    public ShiftResponse assignWorker(
            @PathVariable UUID shiftId,
            @Valid @RequestBody AssignWorkerRequest request
    ) {
        return shiftService.assignWorker(shiftId, request);
    }

    @PostMapping("/{shiftId}/rate-worker")
    public ShiftResponse rateWorker(
            @PathVariable UUID shiftId,
            @Valid @RequestBody RateWorkerRequest request
    ) {
        return shiftService.rateWorker(shiftId, request);
    }

    @PutMapping("/{shiftId}")
    public ShiftResponse updateShift(
            @PathVariable UUID shiftId,
            @Valid @RequestBody UpdateShiftRequest request
    ) {
        return shiftService.updateShift(shiftId, request);
    }

    @DeleteMapping("/{shiftId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteShift(@PathVariable UUID shiftId) {
        shiftService.deleteShift(shiftId);
    }
}
