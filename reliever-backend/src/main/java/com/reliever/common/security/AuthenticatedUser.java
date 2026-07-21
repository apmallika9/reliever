package com.reliever.common.security;

import com.reliever.common.domain.UserRole;

import java.util.UUID;

public record AuthenticatedUser(
        UUID userId,
        String phone,
        UserRole role
) {
}
