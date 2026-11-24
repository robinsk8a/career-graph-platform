// Package handler exposes the API over HTTP.
package handler

import (
	"context"
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"time"

	"github.com/go-chi/chi/v5"
	"github.com/go-chi/chi/v5/middleware"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
	"github.com/robinsk8a/career-graph-platform/apps/api/internal/service"
)

// ShareTokenHeader carries a share-link token. A header (not a query string)
// keeps the token out of access logs, proxy logs and browser history.
const ShareTokenHeader = "X-Share-Token"

// ProfileService is what the handlers need from the service layer.
type ProfileService interface {
	Health(ctx context.Context) error
	Summary(ctx context.Context, username, shareToken string) (model.ProfileSummary, model.Audience, error)
}

// NewRouter wires every route.
func NewRouter(profiles ProfileService, logger *slog.Logger) http.Handler {
	r := chi.NewRouter()
	r.Use(middleware.RequestID)
	r.Use(requestLogger(logger))
	r.Use(middleware.Recoverer)

	h := &handlers{profiles: profiles, logger: logger}
	r.Get("/healthz", h.health)
	r.Route("/v1", func(r chi.Router) {
		r.Get("/profiles/{username}", h.profileSummary)
	})
	return r
}

type handlers struct {
	profiles ProfileService
	logger   *slog.Logger
}

func (h *handlers) health(w http.ResponseWriter, r *http.Request) {
	ctx, cancel := context.WithTimeout(r.Context(), 2*time.Second)
	defer cancel()
	if err := h.profiles.Health(ctx); err != nil {
		h.logger.Error("health check failed", "err", err)
		writeJSON(w, http.StatusServiceUnavailable, map[string]string{"status": "unavailable"})
		return
	}
	writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

func (h *handlers) profileSummary(w http.ResponseWriter, r *http.Request) {
	username := chi.URLParam(r, "username")
	shareToken := r.Header.Get(ShareTokenHeader)

	summary, audience, err := h.profiles.Summary(r.Context(), username, shareToken)
	if errors.Is(err, service.ErrNotFound) {
		writeError(w, http.StatusNotFound, "profile not found")
		return
	}
	if err != nil {
		h.logger.Error("profile summary failed", "err", err)
		writeError(w, http.StatusInternalServerError, "internal error")
		return
	}

	// Responses differ by share token, so shared caches must never store them.
	w.Header().Set("Cache-Control", "private, no-store")
	w.Header().Set("Vary", ShareTokenHeader)
	w.Header().Set("X-Audience", string(audience))
	writeJSON(w, http.StatusOK, summary)
}

func writeJSON(w http.ResponseWriter, status int, body any) {
	w.Header().Set("Content-Type", "application/json; charset=utf-8")
	w.WriteHeader(status)
	_ = json.NewEncoder(w).Encode(body)
}

func writeError(w http.ResponseWriter, status int, message string) {
	writeJSON(w, status, map[string]string{"error": message})
}

// requestLogger logs one line per request. It logs the path only, never the
// query string or headers, so tokens cannot leak into logs.
func requestLogger(logger *slog.Logger) func(http.Handler) http.Handler {
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
			start := time.Now()
			ww := middleware.NewWrapResponseWriter(w, r.ProtoMajor)
			next.ServeHTTP(ww, r)
			logger.Info("request",
				"method", r.Method,
				"path", r.URL.Path,
				"status", ww.Status(),
				"duration_ms", time.Since(start).Milliseconds(),
				"request_id", middleware.GetReqID(r.Context()),
			)
		})
	}
}
