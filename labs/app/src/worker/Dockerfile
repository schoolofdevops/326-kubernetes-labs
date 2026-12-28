# The worker. Two stages: the first compiles the Go program,
# the second holds only the compiled binary.
FROM golang:1.25-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY main.go .
RUN CGO_ENABLED=0 GOOS=linux go build -o worker .

FROM alpine:3.22
ARG APP_VERSION=v1
ENV APP_VERSION=${APP_VERSION}
RUN adduser -D -u 1000 appuser
WORKDIR /app
COPY --from=builder --chown=appuser:appuser /app/worker .
USER appuser
EXPOSE 8081
CMD ["./worker"]
