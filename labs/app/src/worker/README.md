# Worker Service

Go background worker that processes votes from Redis queue to PostgreSQL database.

## Features

- Modern Go 1.21+
- Configurable concurrency
- Health check HTTP endpoint
- Prometheus metrics endpoint
- Structured JSON logging
- Graceful shutdown on SIGTERM
- Multi-stage Docker build

## Endpoints

- `GET /health` - Health check (port 8081)
- `GET /metrics` - Prometheus metrics (port 8081)

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| REDIS_HOST | localhost | Redis hostname |
| REDIS_PORT | 6379 | Redis port |
| POSTGRES_HOST | localhost | PostgreSQL hostname |
| POSTGRES_PORT | 5432 | PostgreSQL port |
| POSTGRES_USER | postgres | PostgreSQL user |
| POSTGRES_PASSWORD | postgres | PostgreSQL password |
| POSTGRES_DB | postgres | PostgreSQL database |
| WORKER_CONCURRENCY | 1 | Number of concurrent workers |
| HEALTH_PORT | 8081 | Health check HTTP port |

## Development

```bash
# Download dependencies
go mod download

# Run locally (ensure Redis and PostgreSQL are available)
export REDIS_HOST=localhost
export POSTGRES_HOST=localhost
go run main.go
```

## Build

```bash
docker build -t instavote/worker:latest .
```

## Run

```bash
docker run \
  -e REDIS_HOST=redis \
  -e POSTGRES_HOST=postgres \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e WORKER_CONCURRENCY=2 \
  instavote/worker:latest
```
