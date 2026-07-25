package com.reliever.storage;

import java.io.InputStream;
import java.net.URI;
import java.time.Duration;

/**
 * Portable object storage port (ADR-0010).
 * Domain code must not depend on R2/S3/MinIO SDKs — only this interface.
 */
public interface ObjectStorage {

    boolean isAvailable();

    void put(String key, InputStream content, long contentLength, String contentType);

    URI createUploadUrl(String key, String contentType, Duration ttl);

    URI createDownloadUrl(String key, Duration ttl);

    void delete(String key);
}
