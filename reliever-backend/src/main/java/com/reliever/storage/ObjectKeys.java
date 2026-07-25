package com.reliever.storage;

import java.util.UUID;

/**
 * Stable object key helpers for Reliever uploads.
 * Persist these keys in Postgres — never file bytes.
 */
public final class ObjectKeys {

    private ObjectKeys() {
    }

    public static String workerProfilePhoto(String userId, String fileName) {
        return "workers/" + userId + "/profile/" + UUID.randomUUID() + "-" + sanitize(fileName);
    }

    public static String workerAadhaar(String userId, String fileName) {
        return "workers/" + userId + "/kyc/aadhaar/" + UUID.randomUUID() + "-" + sanitize(fileName);
    }

    private static String sanitize(String fileName) {
        if (fileName == null || fileName.isBlank()) {
            return "file";
        }
        String base = fileName.replace('\\', '/');
        int slash = base.lastIndexOf('/');
        if (slash >= 0) {
            base = base.substring(slash + 1);
        }
        return base.replaceAll("[^a-zA-Z0-9._-]", "_");
    }
}
