#!/usr/bin/env python3
import os
import logging
import json
import time
import signal
import sys
from datetime import datetime
from flask import Flask, render_template, request, jsonify
from redis import Redis, RedisError
from prometheus_client import Counter, Histogram, generate_latest, CONTENT_TYPE_LATEST
import multiprocessing

# Configure structured JSON logging
class JSONFormatter(logging.Formatter):
    def format(self, record):
        log_obj = {
            'timestamp': datetime.utcnow().isoformat() + 'Z',
            'level': record.levelname,
            'message': record.getMessage(),
            'service': 'vote',
        }
        if record.exc_info:
            log_obj['exception'] = self.formatException(record.exc_info)
        return json.dumps(log_obj)

handler = logging.StreamHandler(sys.stdout)
handler.setFormatter(JSONFormatter())
logging.basicConfig(level=os.environ.get('LOG_LEVEL', 'INFO'), handlers=[handler])
logger = logging.getLogger(__name__)

# Initialize Flask app
app = Flask(__name__)

# Configuration from environment
REDIS_HOST = os.environ.get('REDIS_HOST', 'localhost')
REDIS_PORT = int(os.environ.get('REDIS_PORT', 6379))
PORT = int(os.environ.get('PORT', 8080))
# Shown on the page, so that two versions of the image can be told apart.
APP_VERSION = os.environ.get('APP_VERSION', 'v1')
# When true, the readiness endpoint always fails. Used to build the "v-bad" image.
FAIL_READY = os.environ.get('FAIL_READY', 'false').lower() == 'true'
# Page colour per version.
VERSION_COLOURS = {'v1': '#3b6fd4', 'v2': '#2e9e5b', 'v3': '#8a4fd3'}

# Prometheus metrics
vote_counter = Counter('vote_total', 'Total votes', ['choice'])
http_requests = Counter('http_requests_total', 'HTTP requests', ['method', 'endpoint', 'status'])
http_duration = Histogram('http_request_duration_seconds', 'HTTP request duration', ['method', 'endpoint'])

# Redis connection
redis_client = None

def get_redis():
    """Get or create Redis connection"""
    global redis_client
    if redis_client is None:
        try:
            redis_client = Redis(
                host=REDIS_HOST,
                port=REDIS_PORT,
                socket_connect_timeout=2,
                socket_timeout=2,
                decode_responses=True
            )
            redis_client.ping()
            logger.info(f'Connected to Redis at {REDIS_HOST}:{REDIS_PORT}')
        except RedisError as e:
            logger.error(f'Failed to connect to Redis: {e}')
            redis_client = None
            raise
    return redis_client

@app.before_request
def before_request():
    """Record request start time"""
    request.start_time = time.time()

@app.after_request
def after_request(response):
    """Record metrics after each request"""
    if hasattr(request, 'start_time'):
        duration = time.time() - request.start_time
        http_duration.labels(
            method=request.method,
            endpoint=request.endpoint or 'unknown'
        ).observe(duration)

    http_requests.labels(
        method=request.method,
        endpoint=request.endpoint or 'unknown',
        status=response.status_code
    ).inc()

    return response

@app.route('/')
def index():
    """Main voting interface"""
    return render_template(
        'index.html',
        version=APP_VERSION,
        colour=VERSION_COLOURS.get(APP_VERSION, '#555555'),
        hostname=os.environ.get('HOSTNAME', 'unknown'),
    )

@app.route('/vote', methods=['POST'])
def vote():
    """Submit vote endpoint"""
    data = request.get_json()
    choice = data.get('choice')

    if choice not in ['cats', 'dogs']:
        logger.warning(f'Invalid vote choice: {choice}')
        return jsonify({'error': 'Invalid choice'}), 400

    try:
        redis = get_redis()
        voter_id = request.headers.get('X-Voter-ID', 'anonymous')

        # Store vote in Redis queue
        vote_data = json.dumps({
            'voter_id': voter_id,
            'choice': choice,
            'timestamp': datetime.utcnow().isoformat() + 'Z'
        })
        redis.rpush('votes', vote_data)

        vote_counter.labels(choice=choice).inc()
        logger.info(f'Vote recorded: {choice} from {voter_id}')

        return jsonify({'status': 'success', 'choice': choice}), 200

    except RedisError as e:
        logger.error(f'Redis error: {e}')
        return jsonify({'error': 'Service unavailable'}), 503

@app.route('/health')
def health():
    """Liveness probe"""
    return jsonify({'status': 'healthy'}), 200

@app.route('/ready')
def ready():
    """Readiness probe - checks Redis connection"""
    if FAIL_READY:
        return jsonify({'status': 'not ready', 'reason': 'FAIL_READY is set'}), 503
    try:
        redis = get_redis()
        redis.ping()
        return jsonify({'status': 'ready', 'redis': 'connected'}), 200
    except Exception as e:
        logger.error(f'Readiness check failed: {e}')
        return jsonify({'status': 'not ready', 'redis': 'disconnected'}), 503

@app.route('/version')
def version():
    """Which version of the image answered, and from which container"""
    return jsonify({'service': 'vote', 'version': APP_VERSION, 'hostname': os.environ.get('HOSTNAME', 'unknown')}), 200

@app.route('/metrics')
def metrics():
    """Prometheus metrics endpoint"""
    return generate_latest(), 200, {'Content-Type': CONTENT_TYPE_LATEST}

@app.route('/load')
def generate_load():
    """CPU load generation endpoint for HPA testing"""
    duration = int(request.args.get('duration', 10))
    intensity = float(request.args.get('intensity', 0.5))

    def cpu_intensive_task(seconds):
        end_time = time.time() + seconds
        while time.time() < end_time:
            _ = [i ** 2 for i in range(1000)]

    start = time.time()
    cpu_intensive_task(duration * intensity)
    elapsed = time.time() - start

    logger.info(f'Load generated for {elapsed:.2f}s (requested: {duration}s, intensity: {intensity})')
    return jsonify({
        'duration_requested': duration,
        'intensity': intensity,
        'duration_actual': elapsed
    }), 200

def shutdown_handler(signum, frame):
    """Graceful shutdown handler"""
    logger.info('Shutdown signal received, cleaning up...')
    if redis_client:
        redis_client.close()
    logger.info('Shutdown complete')
    sys.exit(0)

# Register signal handlers
signal.signal(signal.SIGTERM, shutdown_handler)
signal.signal(signal.SIGINT, shutdown_handler)

if __name__ == '__main__':
    logger.info(f'Starting vote service on port {PORT}')
    logger.info(f'Redis: {REDIS_HOST}:{REDIS_PORT}')
    app.run(host='0.0.0.0', port=PORT, debug=False)
