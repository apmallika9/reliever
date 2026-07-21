package com.reliever.auth.otp;

import java.time.Duration;

public interface OtpStore {

    void set(String key, String value, Duration ttl);

    String get(String key);

    void delete(String key);

    long increment(String key);

    void expire(String key, Duration ttl);
}
