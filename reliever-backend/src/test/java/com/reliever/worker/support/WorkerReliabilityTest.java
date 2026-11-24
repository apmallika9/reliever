package com.reliever.worker.support;

import org.junit.jupiter.api.Test;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertTrue;

class WorkerReliabilityTest {

    @Test
    void newWorkerGetsBenefitOfTheDoubt() {
        WorkerReliability.Score score = WorkerReliability.compute(0, 0, 0, 0, null);
        assertEquals(100, score.percent());
        assertEquals(100, score.onTimePercent());
        assertEquals(100, score.completionPercent());
        assertEquals(100, score.responsePercent());
    }

    @Test
    void estimatePercentMatchesComputeWithoutCancellations() {
        int estimated = WorkerReliability.estimatePercent(4.8, 12);
        int computed = WorkerReliability.compute(4.8, 12, 0, 0, null).percent();
        assertEquals(computed, estimated);
    }

    @Test
    void lateArrivalsAndCancellationsReduceScore() {
        WorkerReliability.Score clean = WorkerReliability.compute(5.0, 10, 0, 0, 2);
        WorkerReliability.Score messy = WorkerReliability.compute(5.0, 8, 2, 3, 25);
        assertTrue(clean.percent() > messy.percent());
        assertEquals(55, messy.onTimePercent());
        assertEquals(80, messy.completionPercent());
        assertEquals(55, messy.responsePercent());
    }

    @Test
    void responseBuckets() {
        assertEquals(100, WorkerReliability.compute(5, 5, 0, 0, 1).responsePercent());
        assertEquals(95, WorkerReliability.compute(5, 5, 0, 0, 5).responsePercent());
        assertEquals(85, WorkerReliability.compute(5, 5, 0, 0, 10).responsePercent());
        assertEquals(70, WorkerReliability.compute(5, 5, 0, 0, 20).responsePercent());
        assertEquals(55, WorkerReliability.compute(5, 5, 0, 0, 30).responsePercent());
        assertEquals(92, WorkerReliability.compute(5, 5, 0, 0, null).responsePercent());
    }
}
