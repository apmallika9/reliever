package com.reliever.notification.event;

import java.util.UUID;

public record WorkerInterestExpressedEvent(UUID shiftId, UUID workerId) {
}
