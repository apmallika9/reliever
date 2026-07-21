package com.reliever.auth.otp;

import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ConcurrentMap;

@Component
@ConditionalOnProperty(name = "reliever.security.otp.store", havingValue = "in-memory")
public class InMemoryOtpStore implements OtpStore {

    private final ConcurrentMap<String, Entry> entries = new ConcurrentHashMap<>();

    @Override
    public void set(String key, String value, Duration ttl) {
        entries.put(key, new Entry(value, Instant.now().plus(ttl)));
    }

    @Override
    public String get(String key) {
        Entry entry = entries.get(key);
        if (entry == null) {
            return null;
        }
        if (entry.isExpired()) {
            entries.remove(key, entry);
            return null;
        }
        return entry.value();
    }

    @Override
    public void delete(String key) {
        entries.remove(key);
    }

    @Override
    public long increment(String key) {
        Entry current = entries.get(key);
        if (current != null && current.isExpired()) {
            entries.remove(key, current);
            current = null;
        }

        long next = current == null ? 1L : Long.parseLong(current.value()) + 1L;
        Duration ttl = current == null
                ? Duration.ofMinutes(5)
                : Duration.between(Instant.now(), current.expiresAt());
        if (ttl.isNegative() || ttl.isZero()) {
            ttl = Duration.ofMinutes(5);
        }
        entries.put(key, new Entry(Long.toString(next), Instant.now().plus(ttl)));
        return next;
    }

    @Override
    public void expire(String key, Duration ttl) {
        Entry current = entries.get(key);
        if (current == null || current.isExpired()) {
            return;
        }
        entries.put(key, new Entry(current.value(), Instant.now().plus(ttl)));
    }

    private record Entry(String value, Instant expiresAt) {
        boolean isExpired() {
            return Instant.now().isAfter(expiresAt);
        }
    }
}
