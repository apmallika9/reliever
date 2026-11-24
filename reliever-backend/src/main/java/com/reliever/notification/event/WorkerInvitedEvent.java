package com.reliever.notification.event;

import java.util.UUID;

public record WorkerInvitedEvent(UUID shiftId, UUID workerId) {
}
