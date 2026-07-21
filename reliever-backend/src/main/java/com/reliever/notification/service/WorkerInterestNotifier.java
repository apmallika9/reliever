package com.reliever.notification.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.repository.UserRepository;
import com.reliever.notification.domain.BusinessDeviceToken;
import com.reliever.notification.event.WorkerInterestExpressedEvent;
import com.reliever.notification.fcm.FcmClient;
import com.reliever.notification.repository.BusinessDeviceTokenRepository;
import com.reliever.shop.domain.Shop;
import com.reliever.shop.repository.ShopRepository;
import com.reliever.shift.domain.Shift;
import com.reliever.shift.repository.ShiftRepository;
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
public class WorkerInterestNotifier {

    private static final Logger log = LoggerFactory.getLogger(WorkerInterestNotifier.class);

    private final ShiftRepository shiftRepository;
    private final ShopRepository shopRepository;
    private final UserRepository userRepository;
    private final BusinessDeviceTokenRepository deviceTokenRepository;
    private final FcmClient fcmClient;

    public WorkerInterestNotifier(
            ShiftRepository shiftRepository,
            ShopRepository shopRepository,
            UserRepository userRepository,
            BusinessDeviceTokenRepository deviceTokenRepository,
            FcmClient fcmClient
    ) {
        this.shiftRepository = shiftRepository;
        this.shopRepository = shopRepository;
        this.userRepository = userRepository;
        this.deviceTokenRepository = deviceTokenRepository;
        this.fcmClient = fcmClient;
    }

    @Async
    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    @Transactional(readOnly = true, propagation = Propagation.REQUIRES_NEW)
    public void onWorkerInterest(WorkerInterestExpressedEvent event) {
        try {
            notifyOwner(event.shiftId(), event.workerId());
        } catch (Exception ex) {
            log.warn("Interest push notify failed for shift {}: {}", event.shiftId(), ex.getMessage());
        }
    }

    private void notifyOwner(UUID shiftId, UUID workerId) {
        if (!fcmClient.isReady()) {
            log.debug("Skipping owner FCM for shift {} — FCM not configured", shiftId);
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

        List<String> tokens = deviceTokenRepository.findByUserId(shop.getOwnerId()).stream()
                .map(BusinessDeviceToken::getToken)
                .toList();
        if (tokens.isEmpty()) {
            log.debug("No business device tokens for owner {} (shift {})", shop.getOwnerId(), shiftId);
            return;
        }

        String workerName = userRepository.findById(workerId)
                .map(User::getFullName)
                .filter(name -> name != null && !name.isBlank())
                .orElse("A worker");

        String title = "New candidate for " + shift.getRoleTitle();
        String body = workerName + " is interested · " + shop.getName();

        fcmClient.sendToTokens(
                tokens,
                title,
                body,
                FcmClient.interestData(shiftId.toString()),
                "reliever_business"
        );
        log.info("Queued owner FCM for shift {} to {} token(s)", shiftId, tokens.size());
    }
}
