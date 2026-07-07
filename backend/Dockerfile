# syntax=docker/dockerfile:1
# Multi-stage build — always compiles the latest sources (no stale target/*.jar cache).

FROM maven:3.9.9-eclipse-temurin-21-alpine AS build
WORKDIR /workspace

COPY pom.xml ./pom.xml
COPY backend ./backend

RUN mvn -f pom.xml -pl backend/finance-app -am package -DskipTests -q

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

COPY --from=build /workspace/backend/finance-app/target/finance-app-*.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
