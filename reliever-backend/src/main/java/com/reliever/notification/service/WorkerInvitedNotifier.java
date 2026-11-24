package com.reliever.notification.service;

import com.reliever.business.domain.Business;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.notification.domain.WorkerDeviceToken;
import com.reliever.notification.event.WorkerInvitedEvent;
import com.reliever.notification.fcm.FcmClient;
import com.reliever.notification.repository.WorkerDeviceTokenRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.time.Duration;
import java.time.LocalDateTime;
import java.util.List;
import java.util.UUID;

@Component
public class WorkerInvitedNotifier {

    private static final Logger log = LoggerFactory.getLogger(WorkerInvitedNotifier.class);

    private final ShiftRepository shiftRepository;
    private final BusinessRepository businessRepository;
    private final WorkerDeviceTokenRepository deviceTokenRepository;
    private final FcmClient fcmClient;

    public WorkerInvitedNotifier(
            ShiftRepository shiftRepository,
            BusinessRepository businessRepository,
            WorkerDeviceTokenRepository deviceTokenRepository,
            FcmClient fcmClient
    ) {
        this.shiftRepository = shiftRepository;
        this.businessRepository = businessRepository;
        this.deviceTokenRepository = deviceTokenRepository;
        this.fcmClient = fcmClient;
    }

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    public void onWorkerInvited(WorkerInvitedEvent event) {
        if (!fcmClient.isReady()) {
            log.debug("Skipping invite FCM for shift {} — FCM not configured", event.shiftId());
            return;
        }

        Shift shift = shiftRepository.findById(event.shiftId()).orElse(null);
        if (shift == null) {
            return;
        }
        Business business = businessRepository.findById(shift.getBusinessId()).orElse(null);
        if (business == null) {
            return;
        }

        List<String> tokens = deviceTokenRepository.findByUserIdIn(List.of(event.workerId())).stream()
                .map(WorkerDeviceToken::getToken)
                .distinct()
                .toList();
        if (tokens.isEmpty()) {
            log.debug("No device tokens for invited worker {}", event.workerId());
            return;
        }

        long hours = Math.max(
                1,
                Duration.between(
                        LocalDateTime.of(shift.getShiftDate(), shift.getStartTime()),
                        LocalDateTime.of(shift.getShiftDate(), shift.getEndTime())
                ).toHours()
        );
        String title = "Shift invite";
        String body = business.getName() + " has invited you for a " + hours + "-hour shift.";
        fcmClient.sendToTokens(tokens, title, body, FcmClient.inviteData(shift.getId().toString()));
        log.info("Queued invite FCM for shift {} to worker {}", event.shiftId(), event.workerId());
    }
}
