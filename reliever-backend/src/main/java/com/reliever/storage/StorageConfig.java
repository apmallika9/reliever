package com.reliever.storage;

import com.reliever.config.RelieverProperties;
import com.reliever.storage.s3.S3CompatibleObjectStorage;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class StorageConfig {

    private static final Logger log = LoggerFactory.getLogger(StorageConfig.class);

    @Bean
    ObjectStorage objectStorage(RelieverProperties properties) {
        RelieverProperties.StorageProperties storage = properties.storage();
        if (storage != null && storage.isConfigured()) {
            log.info(
                    "Object storage enabled (S3-compatible). bucket={} endpoint={}",
                    storage.bucket(),
                    storage.resolvedEndpoint() == null ? "(AWS default)" : storage.resolvedEndpoint()
            );
            return new S3CompatibleObjectStorage(storage);
        }
        log.info("Object storage not configured — uploads disabled until RELIEVER_STORAGE_* is set");
        return new NoOpObjectStorage();
    }
}
