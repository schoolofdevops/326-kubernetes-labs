package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"fmt"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"sync"
	"syscall"
	"time"

	"github.com/go-redis/redis/v8"
	_ "github.com/lib/pq"
	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promauto"
	"github.com/prometheus/client_golang/prometheus/promhttp"
)

// Configuration from environment
var (
	redisHost          = getEnv("REDIS_HOST", "localhost")
	redisPort          = getEnv("REDIS_PORT", "6379")
	postgresHost       = getEnv("POSTGRES_HOST", "localhost")
	postgresPort       = getEnv("POSTGRES_PORT", "5432")
	postgresUser       = getEnv("POSTGRES_USER", "postgres")
	postgresPassword   = getEnv("POSTGRES_PASSWORD", "postgres")
	postgresDB         = getEnv("POSTGRES_DB", "postgres")
	workerConcurrency  = getEnvInt("WORKER_CONCURRENCY", 1)
	healthPort         = getEnv("HEALTH_PORT", "8081")
)

// Vote represents a vote message from Redis
type Vote struct {
	VoterID   string `json:"voter_id"`
	Choice    string `json:"choice"`
	Timestamp string `json:"timestamp"`
}

// Prometheus metrics
var (
	votesProcessed = promauto.NewCounter(prometheus.CounterOpts{
		Name: "votes_processed_total",
		Help: "Total number of votes processed",
	})

	queueLength = promauto.NewGauge(prometheus.GaugeOpts{
		Name: "queue_length",
		Help: "Current length of the Redis queue",
	})

	processingErrors = promauto.NewCounter(prometheus.CounterOpts{
		Name: "processing_errors_total",
		Help: "Total number of processing errors",
	})

	votesProcessedByChoice = promauto.NewCounterVec(prometheus.CounterOpts{
		Name: "votes_processed_by_choice_total",
		Help: "Total votes processed by choice",
	}, []string{"choice"})
)

// Logger for structured JSON logging
type Logger struct{}

func (l *Logger) Info(message string, fields map[string]interface{}) {
	l.log("info", message, fields)
}

func (l *Logger) Error(message string, fields map[string]interface{}) {
	l.log("error", message, fields)
}

func (l *Logger) log(level, message string, fields map[string]interface{}) {
	entry := map[string]interface{}{
		"timestamp": time.Now().UTC().Format(time.RFC3339),
		"level":     level,
		"message":   message,
		"service":   "worker",
	}

	for k, v := range fields {
		entry[k] = v
	}

	jsonBytes, _ := json.Marshal(entry)
	fmt.Println(string(jsonBytes))
}

var logger = &Logger{}

// Worker processes votes from Redis to Postgres
type Worker struct {
	redis    *redis.Client
	db       *sql.DB
	ctx      context.Context
	cancel   context.CancelFunc
	wg       sync.WaitGroup
	shutdown bool
	mu       sync.Mutex
}

// NewWorker creates a new worker instance
func NewWorker() (*Worker, error) {
	ctx, cancel := context.WithCancel(context.Background())

	// Connect to Redis
	redisClient := redis.NewClient(&redis.Options{
		Addr:         fmt.Sprintf("%s:%s", redisHost, redisPort),
		DialTimeout:  5 * time.Second,
		ReadTimeout:  3 * time.Second,
		WriteTimeout: 3 * time.Second,
	})

	// Test Redis connection
	if err := redisClient.Ping(ctx).Err(); err != nil {
		cancel()
		return nil, fmt.Errorf("failed to connect to Redis: %w", err)
	}

	logger.Info("Connected to Redis", map[string]interface{}{
		"host": redisHost,
		"port": redisPort,
	})

	// Connect to Postgres
	connStr := fmt.Sprintf(
		"host=%s port=%s user=%s password=%s dbname=%s sslmode=disable",
		postgresHost, postgresPort, postgresUser, postgresPassword, postgresDB,
	)

	db, err := sql.Open("postgres", connStr)
	if err != nil {
		cancel()
		return nil, fmt.Errorf("failed to open database: %w", err)
	}

	// Test database connection
	if err := db.Ping(); err != nil {
		cancel()
		return nil, fmt.Errorf("failed to connect to database: %w", err)
	}

	// The worker and the results page both make sure the table exists,
	// so neither depends on the other starting first.
	if _, err := db.Exec(`CREATE TABLE IF NOT EXISTS votes (
		id SERIAL PRIMARY KEY,
		voter_id VARCHAR(255) NOT NULL,
		choice VARCHAR(50) NOT NULL,
		timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP
	)`); err != nil {
		cancel()
		return nil, fmt.Errorf("failed to create the votes table: %w", err)
	}

	logger.Info("Connected to PostgreSQL", map[string]interface{}{
		"host":     postgresHost,
		"port":     postgresPort,
		"database": postgresDB,
	})

	return &Worker{
		redis:  redisClient,
		db:     db,
		ctx:    ctx,
		cancel: cancel,
	}, nil
}

// Start starts the worker processing
func (w *Worker) Start(concurrency int) {
	logger.Info("Starting worker", map[string]interface{}{
		"concurrency": concurrency,
	})

	for i := 0; i < concurrency; i++ {
		w.wg.Add(1)
		go w.processVotes(i)
	}

	// Start queue length monitor
	w.wg.Add(1)
	go w.monitorQueue()
}

// processVotes processes votes from Redis queue
func (w *Worker) processVotes(workerID int) {
	defer w.wg.Done()

	logger.Info("Worker started", map[string]interface{}{
		"worker_id": workerID,
	})

	for {
		select {
		case <-w.ctx.Done():
			logger.Info("Worker shutting down", map[string]interface{}{
				"worker_id": workerID,
			})
			return
		default:
			// Block pop from Redis queue with timeout
			result, err := w.redis.BLPop(w.ctx, 1*time.Second, "votes").Result()
			if err != nil {
				if err == redis.Nil {
					// No items in queue, continue
					continue
				}
				if err == context.Canceled {
					return
				}
				logger.Error("Failed to pop from queue", map[string]interface{}{
					"worker_id": workerID,
					"error":     err.Error(),
				})
				processingErrors.Inc()
				time.Sleep(1 * time.Second)
				continue
			}

			// Parse vote
			var vote Vote
			if err := json.Unmarshal([]byte(result[1]), &vote); err != nil {
				logger.Error("Failed to parse vote", map[string]interface{}{
					"worker_id": workerID,
					"error":     err.Error(),
					"data":      result[1],
				})
				processingErrors.Inc()
				continue
			}

			// Store in database
			if err := w.storeVote(&vote); err != nil {
				logger.Error("Failed to store vote", map[string]interface{}{
					"worker_id": workerID,
					"error":     err.Error(),
					"vote":      vote,
				})
				processingErrors.Inc()
				continue
			}

			votesProcessed.Inc()
			votesProcessedByChoice.WithLabelValues(vote.Choice).Inc()

			logger.Info("Vote processed", map[string]interface{}{
				"worker_id": workerID,
				"voter_id":  vote.VoterID,
				"choice":    vote.Choice,
			})
		}
	}
}

// storeVote stores a vote in the database
func (w *Worker) storeVote(vote *Vote) error {
	query := `
		INSERT INTO votes (voter_id, choice, timestamp)
		VALUES ($1, $2, $3)
	`

	timestamp, err := time.Parse(time.RFC3339, vote.Timestamp)
	if err != nil {
		timestamp = time.Now()
	}

	_, err = w.db.ExecContext(w.ctx, query, vote.VoterID, vote.Choice, timestamp)
	return err
}

// monitorQueue monitors the Redis queue length
func (w *Worker) monitorQueue() {
	defer w.wg.Done()

	ticker := time.NewTicker(5 * time.Second)
	defer ticker.Stop()

	for {
		select {
		case <-w.ctx.Done():
			return
		case <-ticker.C:
			length, err := w.redis.LLen(w.ctx, "votes").Result()
			if err != nil {
				logger.Error("Failed to get queue length", map[string]interface{}{
					"error": err.Error(),
				})
				continue
			}
			queueLength.Set(float64(length))
		}
	}
}

// Shutdown gracefully shuts down the worker
func (w *Worker) Shutdown() {
	w.mu.Lock()
	if w.shutdown {
		w.mu.Unlock()
		return
	}
	w.shutdown = true
	w.mu.Unlock()

	logger.Info("Shutting down worker", nil)

	// Cancel context to stop all goroutines
	w.cancel()

	// Wait for all goroutines to finish
	w.wg.Wait()

	// Close connections
	if w.redis != nil {
		w.redis.Close()
	}
	if w.db != nil {
		w.db.Close()
	}

	logger.Info("Worker shutdown complete", nil)
}

// Health check handler
func healthHandler(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(http.StatusOK)
	json.NewEncoder(w).Encode(map[string]string{
		"status": "healthy",
	})
}

// Helper functions
func getEnv(key, defaultValue string) string {
	if value := os.Getenv(key); value != "" {
		return value
	}
	return defaultValue
}

func getEnvInt(key string, defaultValue int) int {
	if value := os.Getenv(key); value != "" {
		if intValue, err := strconv.Atoi(value); err == nil {
			return intValue
		}
	}
	return defaultValue
}

func main() {
	logger.Info("Worker starting", map[string]interface{}{
		"redis_host":      redisHost,
		"postgres_host":   postgresHost,
		"concurrency":     workerConcurrency,
		"health_port":     healthPort,
	})

	// Create worker
	worker, err := NewWorker()
	if err != nil {
		logger.Error("Failed to create worker", map[string]interface{}{
			"error": err.Error(),
		})
		os.Exit(1)
	}

	// Start HTTP server for health checks and metrics
	mux := http.NewServeMux()
	mux.HandleFunc("/health", healthHandler)
	mux.Handle("/metrics", promhttp.Handler())

	server := &http.Server{
		Addr:    ":" + healthPort,
		Handler: mux,
	}

	go func() {
		logger.Info("Health server started", map[string]interface{}{
			"port": healthPort,
		})
		if err := server.ListenAndServe(); err != nil && err != http.ErrServerClosed {
			logger.Error("Health server error", map[string]interface{}{
				"error": err.Error(),
			})
		}
	}()

	// Start worker
	worker.Start(workerConcurrency)

	// Wait for shutdown signal
	sigChan := make(chan os.Signal, 1)
	signal.Notify(sigChan, syscall.SIGTERM, syscall.SIGINT)

	sig := <-sigChan
	logger.Info("Received signal", map[string]interface{}{
		"signal": sig.String(),
	})

	// Shutdown health server
	ctx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := server.Shutdown(ctx); err != nil {
		logger.Error("Health server shutdown error", map[string]interface{}{
			"error": err.Error(),
		})
	}

	// Shutdown worker
	worker.Shutdown()
}
