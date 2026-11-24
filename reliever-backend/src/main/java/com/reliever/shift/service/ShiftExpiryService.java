package com.reliever.shift.service;

import com.reliever.common.domain.ShiftStatus;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.EnumSet;
import java.util.List;

@Service
public class ShiftExpiryService {

    private static final Logger log = LoggerFactory.getLogger(ShiftExpiryService.class);

    private final ShiftRepository shiftRepository;

    public ShiftExpiryService(ShiftRepository shiftRepository) {
        this.shiftRepository = shiftRepository;
    }

    @Scheduled(fixedDelayString = "${reliever.shift.expiry-poll-ms:60000}")
    @Transactional
    public void expirePastOpenShiftsScheduled() {
        int expired = expirePastOpenShifts();
        if (expired > 0) {
            log.info("Marked {} past open shift(s) as EXPIRED", expired);
        }
    }

    @Transactional
    public int expirePastOpenShifts() {
        LocalDateTime now = LocalDateTime.now();
        List<Shift> candidates = shiftRepository.findByStatusInOrderByCreatedAtDesc(
                EnumSet.of(
                        ShiftStatus.POSTED,
                        ShiftStatus.MATCHING,
                        ShiftStatus.ASSIGNED,
                        ShiftStatus.EN_ROUTE,
                        ShiftStatus.CHECKED_IN
                )
        );
        int count = 0;
        for (Shift shift : candidates) {
            LocalDateTime start = LocalDateTime.of(shift.getShiftDate(), shift.getStartTime());
            LocalDateTime end = LocalDateTime.of(shift.getShiftDate(), shift.getEndTime());
            boolean pastStart = !start.isAfter(now);
            boolean pastEnd = !end.isAfter(now);
            boolean shouldExpire = switch (shift.getStatus()) {
                case POSTED, MATCHING, ASSIGNED, EN_ROUTE -> pastStart;
                case CHECKED_IN -> pastEnd;
                default -> false;
            };
            if (shouldExpire) {
                shift.expire();
                count++;
            }
        }
        return count;
    }
}

@Component
class ShiftExpiryStartupRunner implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(ShiftExpiryStartupRunner.class);

    private final ShiftExpiryService shiftExpiryService;

    ShiftExpiryStartupRunner(ShiftExpiryService shiftExpiryService) {
        this.shiftExpiryService = shiftExpiryService;
    }

    @Override
    public void run(ApplicationArguments args) {
        int expired = shiftExpiryService.expirePastOpenShifts();
        if (expired > 0) {
            log.info("Marked {} past open shift(s) as EXPIRED on startup", expired);
        }
    }
}
