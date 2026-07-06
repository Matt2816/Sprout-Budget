# syntax=docker/dockerfile:1

FROM eclipse-temurin:21-jre-alpine
WORKDIR /app

# Build the JAR first: mvn -pl finance-app -am package -DskipTests (from backend/)
COPY target/finance-app-*.jar app.jar

EXPOSE 8080
ENTRYPOINT ["java", "-jar", "app.jar"]
