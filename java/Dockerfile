# Stage 1: build the jar with Maven + JDK
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /src
# Copy the pom first so plugin/dependency downloads stay cached
# until pom.xml itself changes.
COPY pom.xml .
RUN mvn -B dependency:go-offline
COPY src ./src
RUN mvn -B package

# Stage 2: runtime image with only the JRE and the jar
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
RUN addgroup -S app && adduser -S app -G app
COPY --from=build /src/target/app.jar app.jar
USER app
ENTRYPOINT ["java", "-jar", "app.jar"]
