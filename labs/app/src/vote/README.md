# Vote Service

Python Flask frontend for the voting application.

## Features

- Modern Python 3.11+ with Flask and Gunicorn
- Responsive voting interface (cats vs dogs)
- Health and readiness probes
- Prometheus metrics endpoint
- CPU load generation for HPA testing
- Structured JSON logging
- Graceful shutdown handling
- Multi-stage Docker build

## Endpoints

- `GET /` - Main voting interface
- `POST /vote` - Submit vote (JSON: `{"choice": "cats"}` or `{"choice": "dogs"}`)
- `GET /health` - Liveness probe
- `GET /ready` - Readiness probe (checks Redis connection)
- `GET /metrics` - Prometheus metrics
- `GET /load?duration=10&intensity=0.5` - CPU load generation

## Configuration

| Variable | Default | Description |
|----------|---------|-------------|
| REDIS_HOST | localhost | Redis hostname |
| REDIS_PORT | 6379 | Redis port |
| LOG_LEVEL | INFO | Logging level |
| PORT | 8080 | HTTP server port |

## Development

```bash
# Create virtual environment
python -m venv venv
source venv/bin/activate  # On Windows: venv\Scripts\activate

# Install dependencies
pip install -r requirements.txt

# Run locally (ensure Redis is available)
export REDIS_HOST=localhost
python app.py
```

## Build

```bash
docker build -t instavote/vote:latest .
```

## Run

```bash
docker run -p 8080:8080 \
  -e REDIS_HOST=redis \
  -e REDIS_PORT=6379 \
  instavote/vote:latest
```
