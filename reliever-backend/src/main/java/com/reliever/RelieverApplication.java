package com.reliever;

import com.reliever.config.DotEnvLoader;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
public class RelieverApplication {

    public static void main(String[] args) {
        DotEnvLoader.load();
        SpringApplication.run(RelieverApplication.class, args);
    }
}
