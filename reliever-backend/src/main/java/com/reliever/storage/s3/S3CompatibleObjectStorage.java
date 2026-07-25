package com.reliever.storage.s3;

import com.reliever.common.exception.ApiException;
import com.reliever.config.RelieverProperties;
import com.reliever.storage.ObjectStorage;
import org.springframework.http.HttpStatus;
import software.amazon.awssdk.auth.credentials.AwsBasicCredentials;
import software.amazon.awssdk.auth.credentials.StaticCredentialsProvider;
import software.amazon.awssdk.core.sync.RequestBody;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.s3.S3Client;
import software.amazon.awssdk.services.s3.S3Configuration;
import software.amazon.awssdk.services.s3.model.DeleteObjectRequest;
import software.amazon.awssdk.services.s3.model.PutObjectRequest;
import software.amazon.awssdk.services.s3.presigner.S3Presigner;
import software.amazon.awssdk.services.s3.presigner.model.GetObjectPresignRequest;
import software.amazon.awssdk.services.s3.presigner.model.PutObjectPresignRequest;

import java.io.InputStream;
import java.net.URI;
import java.time.Duration;

/**
 * S3-compatible adapter (AWS S3, Cloudflare R2, MinIO, …).
 * Switch backends by changing endpoint + credentials only.
 */
public class S3CompatibleObjectStorage implements ObjectStorage {

    private final RelieverProperties.StorageProperties storage;
    private final S3Client s3Client;
    private final S3Presigner s3Presigner;

    public S3CompatibleObjectStorage(RelieverProperties.StorageProperties storage) {
        this.storage = storage;
        AwsBasicCredentials credentials = AwsBasicCredentials.create(
                storage.accessKey(),
                storage.secretKey()
        );
        StaticCredentialsProvider credentialsProvider = StaticCredentialsProvider.create(credentials);
        Region region = Region.of(
                storage.region() == null || storage.region().isBlank() ? "auto" : storage.region().trim()
        );
        S3Configuration s3Configuration = S3Configuration.builder()
                .pathStyleAccessEnabled(storage.resolvedPathStyleAccess())
                .build();

        var clientBuilder = S3Client.builder()
                .credentialsProvider(credentialsProvider)
                .region(region)
                .serviceConfiguration(s3Configuration);
        var presignerBuilder = S3Presigner.builder()
                .credentialsProvider(credentialsProvider)
                .region(region)
                .serviceConfiguration(s3Configuration);

        if (storage.resolvedEndpoint() != null) {
            URI endpoint = URI.create(storage.resolvedEndpoint());
            clientBuilder.endpointOverride(endpoint);
            presignerBuilder.endpointOverride(endpoint);
        }

        this.s3Client = clientBuilder.build();
        this.s3Presigner = presignerBuilder.build();
    }

    @Override
    public boolean isAvailable() {
        return true;
    }

    @Override
    public void put(String key, InputStream content, long contentLength, String contentType) {
        try {
            PutObjectRequest request = PutObjectRequest.builder()
                    .bucket(storage.bucket())
                    .key(key)
                    .contentType(contentType)
                    .build();
            s3Client.putObject(request, RequestBody.fromInputStream(content, contentLength));
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "STORAGE_PUT_FAILED",
                    "Unable to store file"
            );
        }
    }

    @Override
    public URI createUploadUrl(String key, String contentType, Duration ttl) {
        try {
            var put = PutObjectRequest.builder()
                    .bucket(storage.bucket())
                    .key(key)
                    .contentType(contentType)
                    .build();
            var presign = PutObjectPresignRequest.builder()
                    .signatureDuration(ttl)
                    .putObjectRequest(put)
                    .build();
            return s3Presigner.presignPutObject(presign).url().toURI();
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "STORAGE_PRESIGN_FAILED",
                    "Unable to create upload URL"
            );
        }
    }

    @Override
    public URI createDownloadUrl(String key, Duration ttl) {
        try {
            var get = software.amazon.awssdk.services.s3.model.GetObjectRequest.builder()
                    .bucket(storage.bucket())
                    .key(key)
                    .build();
            var presign = GetObjectPresignRequest.builder()
                    .signatureDuration(ttl)
                    .getObjectRequest(get)
                    .build();
            return s3Presigner.presignGetObject(presign).url().toURI();
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "STORAGE_PRESIGN_FAILED",
                    "Unable to create download URL"
            );
        }
    }

    @Override
    public void delete(String key) {
        try {
            s3Client.deleteObject(DeleteObjectRequest.builder()
                    .bucket(storage.bucket())
                    .key(key)
                    .build());
        } catch (Exception ex) {
            throw new ApiException(
                    HttpStatus.BAD_GATEWAY,
                    "STORAGE_DELETE_FAILED",
                    "Unable to delete file"
            );
        }
    }
}
