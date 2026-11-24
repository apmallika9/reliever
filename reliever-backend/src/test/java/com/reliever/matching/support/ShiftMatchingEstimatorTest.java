package com.reliever.matching.support;

import com.reliever.common.domain.ShiftStatus;
import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;

class ShiftMatchingEstimatorTest {

    @Test
    void estimateLikelyMatchMinutesUsesInterestFirst() {
        assertEquals(8, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 3, false));
        assertEquals(12, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 1, false));
    }

    @Test
    void estimateLikelyMatchMinutesUsesNearbyWhenNoInterest() {
        assertEquals(12, ShiftMatchingEstimator.estimateLikelyMatchMinutes(8, 0, false));
        assertEquals(18, ShiftMatchingEstimator.estimateLikelyMatchMinutes(5, 0, false));
        assertEquals(25, ShiftMatchingEstimator.estimateLikelyMatchMinutes(2, 0, false));
        assertEquals(35, ShiftMatchingEstimator.estimateLikelyMatchMinutes(1, 0, false));
        assertEquals(60, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 0, false));
    }

    @Test
    void estimateLikelyMatchMinutesAppliesUrgentFactor() {
        assertEquals(9, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 1, true));
        assertEquals(45, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 0, true));
        assertEquals(6, ShiftMatchingEstimator.estimateLikelyMatchMinutes(0, 3, true));
    }

    @Test
    void estimateArrivalMinutesHandlesStatusAndDistance() {
        assertEquals(1, ShiftMatchingEstimator.estimateArrivalMinutes(null, ShiftStatus.CHECKED_IN));
        assertNull(ShiftMatchingEstimator.estimateArrivalMinutes(null, ShiftStatus.ASSIGNED));

        int assigned = ShiftMatchingEstimator.estimateArrivalMinutes(5.0, ShiftStatus.ASSIGNED);
        assertEquals(22, assigned);

        int enRoute = ShiftMatchingEstimator.estimateArrivalMinutes(5.0, ShiftStatus.EN_ROUTE);
        assertEquals(10, enRoute);
    }

    @Test
    void estimateArrivalMinutesRespectsMinimum() {
        assertEquals(8, ShiftMatchingEstimator.estimateArrivalMinutes(0.1, ShiftStatus.EN_ROUTE));
    }
}
