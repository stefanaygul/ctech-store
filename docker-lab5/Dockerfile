# syntax=docker/dockerfile:1.7
# ---------- builder ----------
FROM golang:1.23-alpine AS builder
WORKDIR /src
COPY app/go.mod ./
RUN go mod download
COPY app/ ./

ARG APP_VERSION=0.0.0-dev
ARG GIT_COMMIT=none
ARG BUILD_DATE=unknown
ARG FEATURE=baseline

RUN CGO_ENABLED=0 GOOS=linux go build -trimpath \
    -ldflags="-s -w \
      -X main.version=${APP_VERSION} \
      -X main.commit=${GIT_COMMIT} \
      -X main.buildAt=${BUILD_DATE} \
      -X main.feature=${FEATURE}" \
    -o /out/server .

# ---------- runtime ----------
FROM alpine:3.20
RUN adduser -D -u 10001 appuser
COPY --from=builder /out/server /usr/local/bin/server

ARG APP_VERSION
ARG GIT_COMMIT
ARG BUILD_DATE
# Surum bilgisi image'in ICINE degil, image'in UZERINE de yazilir.
# Bunlar OCI standart anahtarlari; scanner/registry/admission controller okur.
LABEL org.opencontainers.image.version="${APP_VERSION}" \
      org.opencontainers.image.revision="${GIT_COMMIT}" \
      org.opencontainers.image.created="${BUILD_DATE}" \
      org.opencontainers.image.title="order-service" \
      org.opencontainers.image.source="https://github.com/acme/order-service"

USER appuser
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/server"]
