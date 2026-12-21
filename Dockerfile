# Can be adjusted with docker build --build-arg RUNTIME_IMAGE=mirror.com/openjdk:21
ARG BUILDER_IMAGE=eclipse-temurin:21-jdk@sha256:e96f80a2a47215f3bab2927bbdae032cbd0bee7a402a5efd0a6b55e8dc55771a
ARG RUNTIME_IMAGE=eclipse-temurin:21-jre@sha256:deee19a121792ea973a52def16ed7c845f981a594df0d6a2720023b0d1ea256b

FROM ${BUILDER_IMAGE} AS BUILDER

WORKDIR /app/

ARG KEYCLOAK_VERSION=26.8.2
ARG KEYCLOAK_CLIENT_VERSION=26.0.12
ARG MAVEN_CLI_OPTS="-ntp -B"

COPY .mvn .mvn
COPY mvnw .
COPY pom.xml .

RUN ./mvnw ${MAVEN_CLI_OPTS} -q dependency:go-offline

COPY src src

RUN ./mvnw ${MAVEN_CLI_OPTS} clean package -DskipTests \
    -Dkeycloak.version=${KEYCLOAK_VERSION} -Dkeycloak.client.version=${KEYCLOAK_CLIENT_VERSION} \
    -Dlicense.skipCheckLicense -Dcheckstyle.skip -Dmaven.test.skip=true -Dmaven.site.skip=true \
    -Dmaven.javadoc.skip=true -Dmaven.gitcommitid.skip=true

FROM ${RUNTIME_IMAGE}

ARG JAR=./target/keycloak-config-cli.jar
ENV JAVA_OPTS="" KEYCLOAK_SSL_VERIFY=true IMPORT_FILES_LOCATIONS=file:/config/*

RUN apt-get update \
    && apt-get install -y --no-install-recommends \
        \
        libc6=2.43-2ubuntu2.8 \
        \
        libc-bin=2.43-2ubuntu2.8 \
        \
        libc-gconv-modules-extra=2.43-2ubuntu2.8 \
        \
        locales=2.43-2ubuntu2.8 \
        \
        openssl=3.5.5-1ubuntu3.8 \
        \
        libssl3t64=3.5.5-1ubuntu3.8 \
        \
        openssl-provider-legacy=3.5.5-1ubuntu3.8 \
        \
        util-linux=2.41.3-3ubuntu2.4 \
        \
        bsdutils=1:2.41.3-3ubuntu2.4 \
        \
        mount=2.41.3-3ubuntu2.4 \
        \
        libmount1=2.41.3-3ubuntu2.4 \
        \
        libblkid1=2.41.3-3ubuntu2.4 \
        \
        libuuid1=2.41.3-3ubuntu2.4 \
        \
        libsmartcols1=2.41.3-3ubuntu2.4 \
        \
        login=1:4.16.0-2+really2.41.3-3ubuntu2.4 \
        \
        perl-base=5.40.1-7ubuntu0.7 \
        \
        libexpat1=2.7.4-1ubuntu0.5 \
        \
        libzstd1=1.5.7+dfsg-3ubuntu0.1 \
        \
        passwd=1:4.17.4-2ubuntu3.2 \
        \
        login.defs=1:4.17.4-2ubuntu3.2 \
        \
        curl=8.18.0-1ubuntu2.9 \
        \
        libcurl4t64=8.18.0-1ubuntu2.9 \
        \
        dpkg=1.23.7ubuntu1.1 \
        \
        gcc-16-base=16-20260322-1ubuntu1.1 \
        \
        libgcc-s1=16-20260322-1ubuntu1.1 \
        \
        libstdc++6=16-20260322-1ubuntu1.1 \
        \
        rust-coreutils=0.10.0-1ubuntu2~26.04.2 \
        \
        tar=1.35+dfsg-4ubuntu0.5 \
        \
        wget=1.25.0-2ubuntu4.5 \
        \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /usr/bin/pebble

# $0 represents the first CLI arg which is not inside $@
ENTRYPOINT exec java $JAVA_OPTS -jar /app/keycloak-config-cli.jar $0 $@

COPY --from=BUILDER /app/target/keycloak-config-cli.jar /app/keycloak-config-cli.jar

USER 65534
