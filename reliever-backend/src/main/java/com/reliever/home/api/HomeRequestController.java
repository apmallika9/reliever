package com.reliever.home.api;

import com.reliever.home.dto.HomeMatchingDtos.HomeRequestResponse;
import com.reliever.home.service.HomeMatchingService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/home/requests")
public class HomeRequestController {

    private final HomeMatchingService homeMatchingService;

    public HomeRequestController(HomeMatchingService homeMatchingService) {
        this.homeMatchingService = homeMatchingService;
    }

    @GetMapping
    public List<HomeRequestResponse> listRequests() {
        return homeMatchingService.listRequests();
    }

    @GetMapping("/{requestId}")
    public HomeRequestResponse getRequest(@PathVariable UUID requestId) {
        return homeMatchingService.getRequest(requestId);
    }

    @DeleteMapping("/{requestId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void deleteRequest(@PathVariable UUID requestId) {
        homeMatchingService.deleteRequest(requestId);
    }
}
