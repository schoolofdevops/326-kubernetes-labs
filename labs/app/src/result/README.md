# Result Service

Node.js Express backend for displaying voting results.

## Features

- Modern Node.js 20+ with Express
- Real-time results via WebSocket
- Health and readiness probes
- Prometheus metrics endpoint
- Structured JSON logging
- Graceful shutdown handling
- Multi-stage Docker build

## Endpoints

- `GET /` - Display voting results UI
- `GET /results` - Get results as JSON
- `GET /health` - Liveness probe
- `GET /ready` - Readiness probe (checks Postgres connection)
- `GET /metrics` - Prometheus metrics
- `WS /ws` - WebSocket for real-time updates

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| POSTGRES_HOST | localhost | PostgreSQL hostname |
| POSTGRES_PORT | 5432 | PostgreSQL port |
| POSTGRES_USER | postgres | PostgreSQL user |
| POSTGRES_PASSWORD | postgres | PostgreSQL password |
| POSTGRES_DB | postgres | PostgreSQL database |
| PORT | 8080 | HTTP server port |

## Development

```bash
# Install dependencies
npm install

# Run locally (ensure PostgreSQL is available)
export POSTGRES_HOST=localhost
npm start
```

## Build

```bash
docker build -t instavote/result:latest .
```

## Run

```bash
docker run -p 8080:8080 \
  -e POSTGRES_HOST=postgres \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=postgres \
  -e POSTGRES_DB=postgres \
  instavote/result:latest
```
