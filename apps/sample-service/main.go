// Package main is the paved-road template service: /healthz, /hello and /metrics.
package main

import (
	"encoding/json"
	"log/slog"
	"net/http"
	"os"
	"time"

	"github.com/prometheus/client_golang/prometheus"
	"github.com/prometheus/client_golang/prometheus/promhttp"
)

var (
	requests = prometheus.NewCounterVec(prometheus.CounterOpts{
		Name: "http_requests_total", Help: "HTTP requests by path and status."}, []string{"path", "code"})
	latency = prometheus.NewHistogramVec(prometheus.HistogramOpts{
		Name: "http_request_duration_seconds", Help: "Request latency.", Buckets: prometheus.DefBuckets}, []string{"path"})
)

type statusWriter struct {
	http.ResponseWriter
	code int
}

func (w *statusWriter) WriteHeader(c int) { w.code = c; w.ResponseWriter.WriteHeader(c) }

// instrument records metrics and one structured JSON log line per request.
func instrument(log *slog.Logger, path string, h http.HandlerFunc) http.HandlerFunc {
	return func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		sw := &statusWriter{ResponseWriter: w, code: http.StatusOK}
		h(sw, r)
		d := time.Since(start)
		requests.WithLabelValues(path, http.StatusText(sw.code)).Inc()
		latency.WithLabelValues(path).Observe(d.Seconds())
		log.Info("request", "path", path, "status", sw.code, "duration_ms", d.Milliseconds())
	}
}

func newMux(log *slog.Logger, version string) *http.ServeMux {
	mux := http.NewServeMux()
	mux.HandleFunc("/healthz", instrument(log, "/healthz", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
	}))
	mux.HandleFunc("/hello", instrument(log, "/hello", func(w http.ResponseWriter, _ *http.Request) {
		w.Header().Set("Content-Type", "application/json")
		_ = json.NewEncoder(w).Encode(map[string]string{"message": "hello from the paved road", "version": version})
	}))
	mux.Handle("/metrics", promhttp.Handler())
	return mux
}

func main() {
	log := slog.New(slog.NewJSONHandler(os.Stdout, nil))
	prometheus.MustRegister(requests, latency)
	version := os.Getenv("APP_VERSION")
	if version == "" {
		version = "dev"
	}
	addr := ":" + envOr("PORT", "8080")
	log.Info("starting", "addr", addr, "version", version)
	if err := http.ListenAndServe(addr, newMux(log, version)); err != nil {
		log.Error("server stopped", "err", err)
		os.Exit(1)
	}
}

func envOr(k, d string) string {
	if v := os.Getenv(k); v != "" {
		return v
	}
	return d
}
