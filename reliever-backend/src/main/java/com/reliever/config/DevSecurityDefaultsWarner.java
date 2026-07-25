package com.reliever.config;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.ApplicationArguments;
import org.springframework.boot.ApplicationRunner;
import org.springframework.core.env.Environment;
import org.springframework.stereotype.Component;

import java.util.Arrays;

/**
 * Warns when known local-only JWT / DB defaults are in use.
 * Production has no defaults for these values and will fail without env vars.
 */
@Component
public class DevSecurityDefaultsWarner implements ApplicationRunner {

    private static final Logger log = LoggerFactory.getLogger(DevSecurityDefaultsWarner.class);

    static final String DEV_JWT_SECRET = "dev-only-secret-change-before-production-32chars";
    static final String DEV_DB_PASSWORD = "reliever_dev_password";

    private final RelieverProperties properties;
    private final Environment environment;

    public DevSecurityDefaultsWarner(RelieverProperties properties, Environment environment) {
        this.properties = properties;
        this.environment = environment;
    }

    @Override
    public void run(ApplicationArguments args) {
        boolean prod = Arrays.asList(environment.getActiveProfiles()).contains("prod");
        if (prod) {
            return;
        }

        String jwtSecret = properties.security().jwt().secret();
        if (DEV_JWT_SECRET.equals(jwtSecret)) {
            log.warn(
                    "Using built-in DEV JWT secret — fine for local only. "
                            + "Set RELIEVER_JWT_SECRET before any shared/staging deploy."
            );
        }

        String dbPassword = environment.getProperty("spring.datasource.password");
        if (DEV_DB_PASSWORD.equals(dbPassword)) {
            log.warn(
                    "Using built-in DEV database password (matches docker-compose). "
                            + "Do not expose this Postgres instance beyond localhost."
            );
        }
    }
}
