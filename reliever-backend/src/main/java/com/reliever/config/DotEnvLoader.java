package com.reliever.config;

import java.io.IOException;
import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;

/**
 * Loads KEY=VALUE pairs from a local {@code .env} into JVM system properties
 * so Spring can resolve {@code ${VAR}} placeholders during local development.
 * Existing environment variables / system properties win.
 */
public final class DotEnvLoader {

    private DotEnvLoader() {
    }

    public static void load() {
        Path envFile = resolveEnvFile();
        if (envFile == null) {
            return;
        }
        try {
            List<String> lines = Files.readAllLines(envFile);
            for (String raw : lines) {
                String line = raw.trim();
                if (line.isEmpty() || line.startsWith("#")) {
                    continue;
                }
                int eq = line.indexOf('=');
                if (eq <= 0) {
                    continue;
                }
                String key = line.substring(0, eq).trim();
                String value = line.substring(eq + 1).trim();
                if ((value.startsWith("\"") && value.endsWith("\""))
                        || (value.startsWith("'") && value.endsWith("'"))) {
                    value = value.substring(1, value.length() - 1);
                }
                if (key.isEmpty()) {
                    continue;
                }
                if (System.getenv(key) != null) {
                    continue;
                }
                if (System.getProperty(key) != null) {
                    continue;
                }
                System.setProperty(key, value);
            }
        } catch (IOException ignored) {
            // Local convenience only — fail open without blocking startup.
        }
    }

    private static Path resolveEnvFile() {
        Path cwd = Path.of(".env");
        if (Files.isRegularFile(cwd)) {
            return cwd;
        }
        Path nested = Path.of("reliever-backend", ".env");
        if (Files.isRegularFile(nested)) {
            return nested;
        }
        return null;
    }
}
