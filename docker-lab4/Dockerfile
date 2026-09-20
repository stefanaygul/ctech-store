FROM golang:1.23-alpine AS builder
ARG APP_ENV=prod
WORKDIR /src
COPY app/ ./
RUN CGO_ENABLED=0 go build -trimpath -ldflags="-s -w" -o /out/api .

FROM alpine:3.20
ARG APP_ENV=prod
LABEL app.env=$APP_ENV
# healthcheck'in CMD curl kullanabilmesi icin curl lazim
RUN apk add --no-cache curl
COPY --from=builder /out/api /usr/local/bin/api
EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/api"]
