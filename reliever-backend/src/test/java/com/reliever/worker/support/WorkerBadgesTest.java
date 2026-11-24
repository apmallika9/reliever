package com.reliever.worker.support;

import org.junit.jupiter.api.Test;

import java.util.List;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class WorkerBadgesTest {

    @Test
    void newUnverifiedWorkerHasNoBadges() {
        assertTrue(WorkerBadges.compute(0, 0, false).isEmpty());
    }

    @Test
    void verifiedAddsTrustedWorker() {
        List<String> badges = WorkerBadges.compute(3.0, 1, true);
        assertEquals(List.of("TRUSTED_WORKER"), badges);
    }

    @Test
    void trackRecordUnlocksOnTimeAndTopWorker() {
        List<String> badges = WorkerBadges.compute(4.6, 12, false);
        assertTrue(badges.contains("TOP_WORKER"));
        assertTrue(badges.contains("ALWAYS_ON_TIME"));
        assertFalse(badges.contains("JOBS_30"));
        assertFalse(badges.contains("TRUSTED_WORKER"));
    }

    @Test
    void thirtyJobsAndHighRatingUnlockAll() {
        List<String> badges = WorkerBadges.compute(4.8, 30, false);
        assertEquals(
                List.of("TOP_WORKER", "ALWAYS_ON_TIME", "JOBS_30", "TRUSTED_WORKER"),
                badges
        );
    }
}
