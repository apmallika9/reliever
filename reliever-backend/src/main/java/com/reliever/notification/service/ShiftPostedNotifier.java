package com.reliever.notification.service;

import com.reliever.matching.support.ShiftMatchCriteria;
import com.reliever.notification.domain.WorkerDeviceToken;
import com.reliever.notification.event.ShiftPostedEvent;
import com.reliever.notification.fcm.FcmClient;
import com.reliever.notification.repository.WorkerDeviceTokenRepository;
import com.reliever.shop.domain.Shop;
import com.reliever.shop.repository.ShopRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.util.List;
import java.util.UUID;

@Service
public class ShiftPostedNotifier {

    private static final Logger log = LoggerFactory.getLogger(ShiftPostedNotifier.class);

    private final ShiftRepository shiftRepository;
    private final ShopRepository shopRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final WorkerDeviceTokenRepository deviceTokenRepository;
    private final FcmClient fcmClient;

    public ShiftPostedNotifier(
            ShiftRepository shiftRepository,
            ShopRepository shopRepository,
            WorkerProfileRepository workerProfileRepository,
            WorkerDeviceTokenRepository deviceTokenRepository,
            FcmClient fcmClient
    ) {
        this.shiftRepository = shiftRepository;
        this.shopRepository = shopRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.deviceTokenRepository = deviceTokenRepository;
        this.fcmClient = fcmClient;
    }

    @Async
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    @Transactional(readOnly = true, propagation = Propagation.REQUIRES_NEW)
    public void onShiftPosted(ShiftPostedEvent event) {
        try {
            notifyMatchingWorkers(event.shiftId());
        } catch (Exception ex) {
            log.warn("Shift push notify failed for {}: {}", event.shiftId(), ex.getMessage());
        }
    }

    private void notifyMatchingWorkers(UUID shiftId) {
        if (!fcmClient.isReady()) {
            log.debug("Skipping FCM notify for shift {} — FCM not configured", shiftId);
            return;
        }

        Shift shift = shiftRepository.findById(shiftId).orElse(null);
        if (shift == null) {
            return;
        }
        Shop shop = shopRepository.findById(shift.getShopId()).orElse(null);
        if (shop == null) {
            return;
        }

        List<WorkerProfile> workers = workerProfileRepository.findAll();
        List<UUID> matchedIds = workers.stream()
                .filter(profile -> ShiftMatchCriteria.matchesForNotify(profile, shop, shift))
                .map(WorkerProfile::getUserId)
                .toList();
        if (matchedIds.isEmpty()) {
            log.debug("No matching workers for shift {}", shiftId);
            return;
        }

        List<String> tokens = deviceTokenRepository.findByUserIdIn(matchedIds).stream()
                .map(WorkerDeviceToken::getToken)
                .toList();
        if (tokens.isEmpty()) {
            log.debug("Matched {} workers but no device tokens for shift {}", matchedIds.size(), shiftId);
            return;
        }

        String title = shift.isUrgent() ? "Urgent shift near you" : "New shift near you";
        String body = shop.getName() + " · " + shift.getRoleTitle()
                + " · ₹" + shift.getPayInr()
                + (shop.getLocality() == null || shop.getLocality().isBlank()
                ? ""
                : " · " + shop.getLocality());

        fcmClient.sendToTokens(tokens, title, body, FcmClient.jobData(shiftId.toString()));
        log.info("Queued FCM for shift {} to {} token(s) ({} matched workers)",
                shiftId, tokens.size(), matchedIds.size());
    }
}
