package com.reliever.matching.api;

import com.reliever.matching.dto.MatchingInsightsDtos.MatchingInsightsResponse;
import com.reliever.matching.service.MatchingInsightsService;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/business/matching-insights")
public class BusinessMatchingInsightsController {

    private final MatchingInsightsService matchingInsightsService;

    public BusinessMatchingInsightsController(MatchingInsightsService matchingInsightsService) {
        this.matchingInsightsService = matchingInsightsService;
    }

    @GetMapping
    public MatchingInsightsResponse getInsights() {
        return matchingInsightsService.getInsights();
    }
}
