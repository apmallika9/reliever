package com.reliever.storage;

import com.reliever.common.exception.ApiException;
import org.springframework.http.HttpStatus;

import java.io.InputStream;
import java.net.URI;
import java.time.Duration;

/**
 * Active when object storage credentials are not configured.
 * Keeps the app bootable locally without a bucket.
 */
public class NoOpObjectStorage implements ObjectStorage {

    @Override
    public boolean isAvailable() {
        return false;
    }

    @Override
    public void put(String key, InputStream content, long contentLength, String contentType) {
        throw notConfigured();
    }

    @Override
    public URI createUploadUrl(String key, String contentType, Duration ttl) {
        throw notConfigured();
    }

    @Override
    public URI createDownloadUrl(String key, Duration ttl) {
        throw notConfigured();
    }

    @Override
    public void delete(String key) {
        throw notConfigured();
    }

    private static ApiException notConfigured() {
        return new ApiException(
                HttpStatus.SERVICE_UNAVAILABLE,
                "STORAGE_NOT_CONFIGURED",
                "Object storage is not configured"
        );
    }
}
