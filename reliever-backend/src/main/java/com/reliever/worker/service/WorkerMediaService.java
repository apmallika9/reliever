package com.reliever.worker.service;

import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.SecurityUtils;
import com.reliever.storage.ObjectKeys;
import com.reliever.storage.ObjectStorage;
import com.reliever.worker.domain.WorkerProfile;
import com.reliever.worker.dto.WorkerDtos.ConfirmUploadRequest;
import com.reliever.worker.dto.WorkerDtos.PresignUploadRequest;
import com.reliever.worker.dto.WorkerDtos.PresignUploadResponse;
import com.reliever.worker.dto.WorkerDtos.ProfileResponse;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.net.URI;
import java.time.Duration;
import java.util.Locale;
import java.util.Set;
import java.util.UUID;

@Service
public class WorkerMediaService {

    private static final Duration UPLOAD_URL_TTL = Duration.ofMinutes(15);

    private static final Set<String> PHOTO_CONTENT_TYPES = Set.of(
            "image/jpeg",
            "image/jpg",
            "image/png",
            "image/webp"
    );

    private static final Set<String> AADHAAR_CONTENT_TYPES = Set.of(
            "image/jpeg",
            "image/jpg",
            "image/png",
            "image/webp",
            "application/pdf"
    );

    private final WorkerProfileRepository workerProfileRepository;
    private final ObjectStorage objectStorage;
    private final WorkerService workerService;

    public WorkerMediaService(
            WorkerProfileRepository workerProfileRepository,
            ObjectStorage objectStorage,
            WorkerService workerService
    ) {
        this.workerProfileRepository = workerProfileRepository;
        this.objectStorage = objectStorage;
        this.workerService = workerService;
    }

    @Transactional(readOnly = true)
    public PresignUploadResponse createProfilePhotoUploadUrl(PresignUploadRequest request) {
        requireStorage();
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());
        String contentType = normalizeContentType(request.contentType(), PHOTO_CONTENT_TYPES);
        String key = ObjectKeys.workerProfilePhoto(current.userId().toString(), request.fileName());
        URI uploadUrl = objectStorage.createUploadUrl(key, contentType, UPLOAD_URL_TTL);
        return new PresignUploadResponse(
                uploadUrl.toString(),
                key,
                "PUT",
                contentType,
                UPLOAD_URL_TTL.getSeconds()
        );
    }

    @Transactional
    public ProfileResponse confirmProfilePhoto(ConfirmUploadRequest request) {
        requireStorage();
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = requireProfile(current.userId());
        String contentType = normalizeContentType(request.contentType(), PHOTO_CONTENT_TYPES);
        String expectedPrefix = "workers/" + current.userId() + "/profile/";
        requireOwnedKey(request.objectKey(), expectedPrefix);

        String previous = profile.getProfilePhotoKey();
        profile.setProfilePhoto(request.objectKey().trim(), contentType);
        workerProfileRepository.save(profile);
        deleteQuietly(previous, request.objectKey());
        return workerService.getProfile();
    }

    @Transactional
    public ProfileResponse deleteProfilePhoto() {
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = requireProfile(current.userId());
        String previous = profile.getProfilePhotoKey();
        profile.clearProfilePhoto();
        workerProfileRepository.save(profile);
        deleteQuietly(previous, null);
        return workerService.getProfile();
    }

    @Transactional(readOnly = true)
    public PresignUploadResponse createAadhaarUploadUrl(PresignUploadRequest request) {
        requireStorage();
        AuthenticatedUser current = SecurityUtils.requireUser();
        requireProfile(current.userId());
        String contentType = normalizeContentType(request.contentType(), AADHAAR_CONTENT_TYPES);
        String key = ObjectKeys.workerAadhaar(current.userId().toString(), request.fileName());
        URI uploadUrl = objectStorage.createUploadUrl(key, contentType, UPLOAD_URL_TTL);
        return new PresignUploadResponse(
                uploadUrl.toString(),
                key,
                "PUT",
                contentType,
                UPLOAD_URL_TTL.getSeconds()
        );
    }

    @Transactional
    public ProfileResponse confirmAadhaar(ConfirmUploadRequest request) {
        requireStorage();
        AuthenticatedUser current = SecurityUtils.requireUser();
        WorkerProfile profile = requireProfile(current.userId());
        String contentType = normalizeContentType(request.contentType(), AADHAAR_CONTENT_TYPES);
        String expectedPrefix = "workers/" + current.userId() + "/kyc/aadhaar/";
        requireOwnedKey(request.objectKey(), expectedPrefix);

        String previous = profile.getAadhaarObjectKey();
        profile.setAadhaarDocument(request.objectKey().trim(), contentType);
        workerProfileRepository.save(profile);
        deleteQuietly(previous, request.objectKey());
        return workerService.getProfile();
    }

    private void requireStorage() {
        if (!objectStorage.isAvailable()) {
            throw new ApiException(
                    HttpStatus.SERVICE_UNAVAILABLE,
                    "STORAGE_NOT_CONFIGURED",
                    "Object storage is not configured"
            );
        }
    }

    private WorkerProfile requireProfile(UUID userId) {
        return workerProfileRepository.findById(userId)
                .orElseThrow(() -> new ApiException(
                        HttpStatus.NOT_FOUND,
                        "PROFILE_NOT_FOUND",
                        "Complete onboarding first"
                ));
    }

    private static void requireOwnedKey(String objectKey, String expectedPrefix) {
        if (objectKey == null || objectKey.isBlank() || !objectKey.trim().startsWith(expectedPrefix)) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_OBJECT_KEY", "Invalid upload key");
        }
        if (objectKey.contains("..")) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_OBJECT_KEY", "Invalid upload key");
        }
    }

    private static String normalizeContentType(String contentType, Set<String> allowed) {
        if (contentType == null || contentType.isBlank()) {
            throw new ApiException(HttpStatus.BAD_REQUEST, "INVALID_CONTENT_TYPE", "Content type is required");
        }
        String normalized = contentType.trim().toLowerCase(Locale.ROOT);
        int semi = normalized.indexOf(';');
        if (semi >= 0) {
            normalized = normalized.substring(0, semi).trim();
        }
        if ("image/jpg".equals(normalized)) {
            normalized = "image/jpeg";
        }
        if (!allowed.contains(normalized)) {
            throw new ApiException(
                    HttpStatus.BAD_REQUEST,
                    "INVALID_CONTENT_TYPE",
                    "Unsupported file type"
            );
        }
        return normalized;
    }

    private void deleteQuietly(String previousKey, String keepKey) {
        if (previousKey == null || previousKey.isBlank()) {
            return;
        }
        if (keepKey != null && previousKey.equals(keepKey.trim())) {
            return;
        }
        if (!objectStorage.isAvailable()) {
            return;
        }
        try {
            objectStorage.delete(previousKey);
        } catch (Exception ignored) {
            // Best-effort cleanup; metadata already updated.
        }
    }
}
