# Multi-stage build for Reliever API (Java 21).
# Usage:
#   docker compose up --build
#   docker build -t reliever-backend .
#
# Runtime: set SPRING_PROFILES_ACTIVE=docker (compose) or prod (+ env vars).

FROM eclipse-temurin:21-jdk-alpine AS build
WORKDIR /workspace

COPY mvnw pom.xml ./
COPY .mvn .mvn
COPY config config
RUN chmod +x mvnw

COPY src src
# Skip Checkstyle in image builds (run it in CI/local). Keeps Docker packaging focused on the jar.
RUN ./mvnw -q -B -DskipTests -Dcheckstyle.skip=true package \
    && cp target/reliever-backend-*.jar /workspace/app.jar

FROM eclipse-temurin:21-jre-alpine AS runtime
WORKDIR /app

RUN apk add --no-cache curl \
    && addgroup -S reliever \
    && adduser -S -G reliever reliever

USER reliever

COPY --from=build /workspace/app.jar /app/app.jar

EXPOSE 8080

ENV JAVA_OPTS="-XX:MaxRAMPercentage=75.0"
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar /app/app.jar"]
