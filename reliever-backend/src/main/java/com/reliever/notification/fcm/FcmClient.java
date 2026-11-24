package com.reliever.notification.fcm;

import com.google.auth.oauth2.GoogleCredentials;
import com.google.firebase.FirebaseApp;
import com.google.firebase.FirebaseOptions;
import com.google.firebase.messaging.AndroidConfig;
import com.google.firebase.messaging.AndroidNotification;
import com.google.firebase.messaging.BatchResponse;
import com.google.firebase.messaging.FirebaseMessaging;
import com.google.firebase.messaging.FirebaseMessagingException;
import com.google.firebase.messaging.MulticastMessage;
import com.google.firebase.messaging.Notification;
import com.google.firebase.messaging.SendResponse;
import com.reliever.config.RelieverProperties;
import com.reliever.notification.repository.BusinessDeviceTokenRepository;
import com.reliever.notification.repository.WorkerDeviceTokenRepository;
import jakarta.annotation.PostConstruct;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.io.ByteArrayInputStream;
import java.io.FileInputStream;
import java.io.InputStream;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@Component
public class FcmClient {

    private static final Logger log = LoggerFactory.getLogger(FcmClient.class);
    private static final int MAX_TOKENS_PER_BATCH = 500;

    private final RelieverProperties properties;
    private final WorkerDeviceTokenRepository workerDeviceTokenRepository;
    private final BusinessDeviceTokenRepository businessDeviceTokenRepository;
    private boolean ready;

    public FcmClient(
            RelieverProperties properties,
            WorkerDeviceTokenRepository workerDeviceTokenRepository,
            BusinessDeviceTokenRepository businessDeviceTokenRepository
    ) {
        this.properties = properties;
        this.workerDeviceTokenRepository = workerDeviceTokenRepository;
        this.businessDeviceTokenRepository = businessDeviceTokenRepository;
    }

    @PostConstruct
    void init() {
        if (properties.fcm() == null || !properties.fcm().isConfigured()) {
            log.info("FCM not configured — shift push notifications will be skipped");
            ready = false;
            return;
        }
        try {
            if (FirebaseApp.getApps().isEmpty()) {
                FirebaseOptions options = FirebaseOptions.builder()
                        .setCredentials(loadCredentials())
                        .build();
                FirebaseApp.initializeApp(options);
            }
            ready = true;
            log.info("FCM client initialized");
        } catch (Exception ex) {
            ready = false;
            log.warn("FCM initialization failed — notifications disabled: {}", ex.getMessage());
        }
    }

    public boolean isReady() {
        return ready;
    }

    public void sendToTokens(List<String> tokens, String title, String body, Map<String, String> data) {
        sendToTokens(tokens, title, body, data, "reliever_jobs");
    }

    public void sendToTokens(
            List<String> tokens,
            String title,
            String body,
            Map<String, String> data,
            String androidChannelId
    ) {
        if (!ready || tokens == null || tokens.isEmpty()) {
            return;
        }
        List<String> distinct = tokens.stream().filter(t -> t != null && !t.isBlank()).distinct().toList();
        for (int i = 0; i < distinct.size(); i += MAX_TOKENS_PER_BATCH) {
            List<String> batch = distinct.subList(i, Math.min(i + MAX_TOKENS_PER_BATCH, distinct.size()));
            sendBatch(batch, title, body, data == null ? Map.of() : data, androidChannelId);
        }
    }

    private void sendBatch(List<String> tokens, String title, String body, Map<String, String> data) {
        sendBatch(tokens, title, body, data, "reliever_jobs");
    }

    private void sendBatch(
            List<String> tokens,
            String title,
            String body,
            Map<String, String> data,
            String androidChannelId
    ) {
        try {
            MulticastMessage message = MulticastMessage.builder()
                    .addAllTokens(tokens)
                    .setNotification(Notification.builder().setTitle(title).setBody(body).build())
                    .putAllData(data)
                    .setAndroidConfig(AndroidConfig.builder()
                            .setPriority(AndroidConfig.Priority.HIGH)
                            .setNotification(AndroidNotification.builder()
                                    .setChannelId(androidChannelId)
                                    .setClickAction("FLUTTER_NOTIFICATION_CLICK")
                                    .build())
                            .build())
                    .build();
            BatchResponse response = FirebaseMessaging.getInstance().sendEachForMulticast(message);
            pruneInvalidTokens(tokens, response);
            log.info("FCM multicast: success={}, failure={}", response.getSuccessCount(), response.getFailureCount());
        } catch (FirebaseMessagingException ex) {
            log.warn("FCM send failed: {}", ex.getMessage());
        } catch (Exception ex) {
            log.warn("FCM send unexpected error: {}", ex.getMessage());
        }
    }

    private void pruneInvalidTokens(List<String> tokens, BatchResponse response) {
        List<SendResponse> responses = response.getResponses();
        List<String> invalid = new ArrayList<>();
        for (int i = 0; i < responses.size(); i++) {
            SendResponse sendResponse = responses.get(i);
            if (sendResponse.isSuccessful()) {
                continue;
            }
            FirebaseMessagingException error = sendResponse.getException();
            if (error == null) {
                continue;
            }
            String code = error.getMessagingErrorCode() == null
                    ? ""
                    : error.getMessagingErrorCode().name();
            if ("UNREGISTERED".equals(code) || "INVALID_ARGUMENT".equals(code)) {
                invalid.add(tokens.get(i));
            }
        }
        for (String token : invalid) {
            workerDeviceTokenRepository.deleteByToken(token);
            businessDeviceTokenRepository.deleteByToken(token);
        }
    }

    private GoogleCredentials loadCredentials() throws Exception {
        RelieverProperties.FcmProperties fcm = properties.fcm();
        if (fcm.credentialsJson() != null && !fcm.credentialsJson().isBlank()) {
            try (InputStream in = new ByteArrayInputStream(
                    fcm.credentialsJson().getBytes(StandardCharsets.UTF_8))) {
                return GoogleCredentials.fromStream(in);
            }
        }
        try (InputStream in = new FileInputStream(fcm.credentialsPath().trim())) {
            return GoogleCredentials.fromStream(in);
        }
    }

    public static Map<String, String> jobData(String shiftId) {
        Map<String, String> data = new HashMap<>();
        data.put("type", "SHIFT_POSTED");
        data.put("shiftId", shiftId);
        return data;
    }

    public static Map<String, String> interestData(String shiftId) {
        Map<String, String> data = new HashMap<>();
        data.put("type", "WORKER_INTERESTED");
        data.put("shiftId", shiftId);
        return data;
    }

    public static Map<String, String> inviteData(String shiftId) {
        Map<String, String> data = new HashMap<>();
        data.put("type", "WORKER_INVITED");
        data.put("shiftId", shiftId);
        return data;
    }
}
