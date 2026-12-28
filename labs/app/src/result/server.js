const express = require('express');
const { Pool } = require('pg');
const promClient = require('prom-client');
const WebSocket = require('ws');
const http = require('http');
const morgan = require('morgan');
const path = require('path');

// Configuration from environment
const PORT = process.env.PORT || 8080;
const POSTGRES_HOST = process.env.POSTGRES_HOST || 'localhost';
const POSTGRES_PORT = process.env.POSTGRES_PORT || 5432;
const POSTGRES_USER = process.env.POSTGRES_USER || 'postgres';
const POSTGRES_PASSWORD = process.env.POSTGRES_PASSWORD || 'postgres';
const POSTGRES_DB = process.env.POSTGRES_DB || 'postgres';

// Structured JSON logging
const log = (level, message, meta = {}) => {
    console.log(JSON.stringify({
        timestamp: new Date().toISOString(),
        level,
        message,
        service: 'result',
        ...meta
    }));
};

// Initialize Express
const app = express();
const server = http.createServer(app);

// Initialize WebSocket server
const wss = new WebSocket.Server({ server, path: '/ws' });

// Prometheus metrics
const register = new promClient.Registry();
promClient.collectDefaultMetrics({ register });

const httpRequests = new promClient.Counter({
    name: 'http_requests_total',
    help: 'Total HTTP requests',
    labelNames: ['method', 'endpoint', 'status'],
    registers: [register]
});

const httpDuration = new promClient.Histogram({
    name: 'http_request_duration_seconds',
    help: 'HTTP request duration',
    labelNames: ['method', 'endpoint'],
    registers: [register]
});

const wsConnections = new promClient.Gauge({
    name: 'websocket_connections',
    help: 'Active WebSocket connections',
    registers: [register]
});

// PostgreSQL connection pool
const pool = new Pool({
    host: POSTGRES_HOST,
    port: POSTGRES_PORT,
    user: POSTGRES_USER,
    password: POSTGRES_PASSWORD,
    database: POSTGRES_DB,
    max: 10,
    idleTimeoutMillis: 30000,
    connectionTimeoutMillis: 5000,
});

// Initialize database
async function initDatabase() {
    try {
        await pool.query(`
            CREATE TABLE IF NOT EXISTS votes (
                id SERIAL PRIMARY KEY,
                voter_id VARCHAR(255) NOT NULL,
                choice VARCHAR(50) NOT NULL,
                timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
            )
        `);
        log('info', 'Database initialized');
    } catch (error) {
        log('error', 'Failed to initialize database', { error: error.message });
        throw error;
    }
}

// Middleware
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

// Custom morgan format for JSON logging
morgan.token('json', (req, res) => {
    return JSON.stringify({
        timestamp: new Date().toISOString(),
        level: 'info',
        message: 'HTTP request',
        service: 'result',
        method: req.method,
        url: req.url,
        status: res.statusCode,
        contentLength: res.get('content-length'),
        responseTime: res.get('X-Response-Time')
    });
});

app.use((req, res, next) => {
    req.startTime = Date.now();
    res.on('finish', () => {
        const duration = (Date.now() - req.startTime) / 1000;
        httpDuration.labels(req.method, req.route?.path || req.path).observe(duration);
        httpRequests.labels(req.method, req.route?.path || req.path, res.statusCode).inc();
    });
    next();
});

// Routes
app.get('/', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'index.html'));
});

app.get('/results', async (req, res) => {
    try {
        const result = await pool.query(`
            SELECT choice, COUNT(*) as votes
            FROM votes
            GROUP BY choice
        `);

        const results = {
            cats: 0,
            dogs: 0,
            total: 0
        };

        result.rows.forEach(row => {
            results[row.choice] = parseInt(row.votes);
            results.total += parseInt(row.votes);
        });

        res.json(results);
    } catch (error) {
        log('error', 'Failed to fetch results', { error: error.message });
        res.status(500).json({ error: 'Failed to fetch results' });
    }
});

app.get('/health', (req, res) => {
    res.json({ status: 'healthy' });
});

app.get('/ready', async (req, res) => {
    try {
        await pool.query('SELECT 1');
        res.json({ status: 'ready', postgres: 'connected' });
    } catch (error) {
        log('error', 'Readiness check failed', { error: error.message });
        res.status(503).json({ status: 'not ready', postgres: 'disconnected' });
    }
});

// Which version of the image answered.
app.get('/version', (req, res) => {
    res.json({ service: 'result', version: process.env.APP_VERSION || 'v1', hostname: process.env.HOSTNAME || 'unknown' });
});

// How many stored votes carry this voter id. A lab casts one vote with a
// fresh id and reads it back here: proof that the vote travelled from the
// web front end through the queue and the worker into the database.
app.get('/votes/:voterId', async (req, res) => {
    try {
        const result = await pool.query('SELECT COUNT(*) AS votes FROM votes WHERE voter_id = $1', [req.params.voterId]);
        res.json({ voter_id: req.params.voterId, votes: parseInt(result.rows[0].votes) });
    } catch (error) {
        log('error', 'Failed to count votes for a voter', { error: error.message });
        res.status(500).json({ error: 'Failed to count votes' });
    }
});

app.get('/metrics', async (req, res) => {
    res.set('Content-Type', register.contentType);
    res.end(await register.metrics());
});

// WebSocket handling
wss.on('connection', (ws) => {
    wsConnections.inc();
    log('info', 'WebSocket client connected', { connections: wss.clients.size });

    ws.on('close', () => {
        wsConnections.dec();
        log('info', 'WebSocket client disconnected', { connections: wss.clients.size });
    });

    ws.on('error', (error) => {
        log('error', 'WebSocket error', { error: error.message });
    });
});

// Broadcast results to all connected WebSocket clients
async function broadcastResults() {
    try {
        const result = await pool.query(`
            SELECT choice, COUNT(*) as votes
            FROM votes
            GROUP BY choice
        `);

        const results = {
            cats: 0,
            dogs: 0,
            total: 0
        };

        result.rows.forEach(row => {
            results[row.choice] = parseInt(row.votes);
            results.total += parseInt(row.votes);
        });

        const message = JSON.stringify(results);

        wss.clients.forEach((client) => {
            if (client.readyState === WebSocket.OPEN) {
                client.send(message);
            }
        });
    } catch (error) {
        log('error', 'Failed to broadcast results', { error: error.message });
    }
}

// Graceful shutdown
let shuttingDown = false;

async function shutdown() {
    if (shuttingDown) return;
    shuttingDown = true;

    log('info', 'Shutdown signal received, cleaning up...');

    // Close WebSocket connections
    wss.clients.forEach((client) => {
        client.close();
    });

    // Close server
    server.close(() => {
        log('info', 'HTTP server closed');
    });

    // Close database connections
    await pool.end();
    log('info', 'Database connections closed');

    log('info', 'Shutdown complete');
    process.exit(0);
}

process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);

// Start server
async function start() {
    try {
        await initDatabase();

        server.listen(PORT, '0.0.0.0', () => {
            log('info', 'Result service started', {
                port: PORT,
                postgres: `${POSTGRES_HOST}:${POSTGRES_PORT}`,
                database: POSTGRES_DB
            });
        });

        // Poll database and broadcast updates every 2 seconds
        setInterval(broadcastResults, 2000);

    } catch (error) {
        log('error', 'Failed to start server', { error: error.message });
        process.exit(1);
    }
}

start();
