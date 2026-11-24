package com.reliever.auth.service;

import com.reliever.auth.domain.User;
import com.reliever.auth.dto.AuthDtos.AuthIntent;
import com.reliever.auth.dto.AuthDtos.AuthResponse;
import com.reliever.auth.otp.OtpDeliveryResult;
import com.reliever.auth.otp.OtpDeliveryService;
import com.reliever.auth.otp.OtpStore;
import com.reliever.auth.dto.AuthDtos.OtpRequestResponse;
import com.reliever.auth.dto.AuthDtos.OtpRequest;
import com.reliever.auth.dto.AuthDtos.OtpVerifyRequest;
import com.reliever.auth.repository.UserRepository;
import com.reliever.common.domain.UserRole;
import com.reliever.common.exception.ApiException;
import com.reliever.common.security.AuthenticatedUser;
import com.reliever.common.security.JwtService;
import com.reliever.config.RelieverProperties;
import com.reliever.business.repository.BusinessRepository;
import com.reliever.home.repository.HomeProfileRepository;
import com.reliever.worker.repository.WorkerProfileRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.security.SecureRandom;
import java.time.Duration;
import java.util.Locale;

@Service
public class AuthService {

    private static final Logger log = LoggerFactory.getLogger(AuthService.class);
    private static final String OTP_KEY_PREFIX = "otp:";
    private static final String OTP_ATTEMPTS_PREFIX = "otp-attempts:";

    private final UserRepository userRepository;
    private final BusinessRepository businessRepository;
    private final WorkerProfileRepository workerProfileRepository;
    private final HomeProfileRepository homeProfileRepository;
    private final OtpStore otpStore;
    private final OtpDeliveryService otpDeliveryService;
    private final JwtService jwtService;
    private final RelieverProperties properties;
    private final SecureRandom secureRandom = new SecureRandom();

    public AuthService(
            UserRepository userRepository,
            BusinessRepository businessRepository,
            WorkerProfileRepository workerProfileRepository,
            HomeProfileRepository homeProfileRepository,
            OtpStore otpStore,
            OtpDeliveryService otpDeliveryService,
            JwtService jwtService,
            RelieverProperties properties
    ) {
        this.userRepository = userRepository;
        this.businessRepository = businessRepository;
        this.workerProfileRepository = workerProfileRepository;
        this.homeProfileRepository = homeProfileRepository;
        this.otpStore = otpStore;
        this.otpDeliveryService = otpDeliveryService;
        this.jwtService = jwtService;
        this.properties = properties;
    }

    public OtpRequestResponse requestOtp(OtpRequest request) {
        String phone = normalizePhone(request.phone());
        AuthIntent intent = request.intent();

        if (intent == AuthIntent.LOGIN) {
            if (!userRepository.existsByPhone(phone)) {
                throw new ApiException(
                        HttpStatus.NOT_FOUND,
                        "ACCOUNT_NOT_FOUND",
                        "No account found for this phone number. Please create an account."
                );
            }
        } else if (intent == AuthIntent.SIGNUP && userRepository.existsByPhone(phone)) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "ACCOUNT_EXISTS",
                    "An account already exists for this phone number. Please sign in."
            );
        }

        String otp = generateOtp();
        Duration ttl = properties.security().otp().ttl();

        otpStore.set(otpKey(phone), otp, ttl);
        otpStore.set(roleKey(phone), request.role().name(), ttl);
        otpStore.set(intentKey(phone), intent.name(), ttl);
        otpStore.delete(attemptsKey(phone));

        OtpDeliveryResult delivery = otpDeliveryService.deliver(phone, otp);
        return new OtpRequestResponse(
                delivery.message(),
                delivery.devOtp(),
                delivery.deliveryMode().name()
        );
    }

    @Transactional
    public AuthResponse verifyOtp(OtpVerifyRequest request) {
        String phone = normalizePhone(request.phone());
        validateOtpAttempts(phone);
        String storedOtp = otpStore.get(otpKey(phone));

        if (storedOtp == null || !storedOtp.equals(request.otp())) {
            incrementAttempts(phone);
            throw new ApiException(HttpStatus.UNAUTHORIZED, "INVALID_OTP", "Invalid or expired OTP");
        }

        String roleValue = otpStore.get(roleKey(phone));
        UserRole requestedRole = roleValue == null ? UserRole.OWNER : UserRole.valueOf(roleValue);
        String intentValue = otpStore.get(intentKey(phone));
        AuthIntent intent = intentValue == null ? AuthIntent.SIGNUP : AuthIntent.valueOf(intentValue);

        otpStore.delete(otpKey(phone));
        otpStore.delete(roleKey(phone));
        otpStore.delete(intentKey(phone));
        otpStore.delete(attemptsKey(phone));

        User user;
        if (intent == AuthIntent.LOGIN) {
            user = userRepository.findByPhone(phone)
                    .orElseThrow(() -> new ApiException(
                            HttpStatus.NOT_FOUND,
                            "ACCOUNT_NOT_FOUND",
                            "No account found for this phone number. Please create an account."
                    ));
        } else {
            user = userRepository.findByPhone(phone)
                    .orElseGet(() -> userRepository.save(new User(phone, requestedRole)));
        }

        if (!user.isActive()) {
            throw new ApiException(HttpStatus.FORBIDDEN, "USER_DISABLED", "User account is disabled");
        }

        if (user.getRole() != requestedRole) {
            throw new ApiException(
                    HttpStatus.CONFLICT,
                    "ROLE_MISMATCH",
                    "This phone is registered for a different Reliever app"
            );
        }

        if (!user.isVerified()) {
            user.setVerified(true);
        }

        AuthenticatedUser principal = new AuthenticatedUser(user.getId(), user.getPhone(), user.getRole());
        String token = jwtService.generateAccessToken(principal);
        boolean onboardingComplete = switch (user.getRole()) {
            case OWNER -> businessRepository.existsByOwnerId(user.getId());
            case WORKER -> workerProfileRepository.existsByUserId(user.getId());
            case HOME -> homeProfileRepository.existsByUserId(user.getId());
        };

        return new AuthResponse(
                token,
                "Bearer",
                properties.security().jwt().accessTokenTtl().toSeconds(),
                onboardingComplete
        );
    }

    private void validateOtpAttempts(String phone) {
        String attemptsValue = otpStore.get(attemptsKey(phone));
        int attempts = attemptsValue == null ? 0 : Integer.parseInt(attemptsValue);
        if (attempts >= properties.security().otp().maxAttempts()) {
            throw new ApiException(HttpStatus.TOO_MANY_REQUESTS, "OTP_LOCKED", "Too many invalid OTP attempts");
        }
    }

    private void incrementAttempts(String phone) {
        String key = attemptsKey(phone);
        long attempts = otpStore.increment(key);
        if (attempts == 1L) {
            otpStore.expire(key, properties.security().otp().ttl());
        }
    }

    private String generateOtp() {
        int value = secureRandom.nextInt(1_000_000);
        return String.format(Locale.ROOT, "%06d", value);
    }

    private String normalizePhone(String phone) {
        return phone.trim().replace(" ", "");
    }

    private String roleKey(String phone) {
        return "otp-role:" + phone;
    }

    private String intentKey(String phone) {
        return "otp-intent:" + phone;
    }

    private String otpKey(String phone) {
        return OTP_KEY_PREFIX + phone;
    }

    private String attemptsKey(String phone) {
        return OTP_ATTEMPTS_PREFIX + phone;
    }

    private String maskPhone(String phone) {
        if (phone.length() < 4) {
            return "****";
        }
        return "****" + phone.substring(phone.length() - 4);
    }
}
