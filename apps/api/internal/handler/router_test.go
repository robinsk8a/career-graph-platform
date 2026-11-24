package handler

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"io"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"github.com/google/uuid"

	"github.com/robinsk8a/career-graph-platform/apps/api/internal/model"
	"github.com/robinsk8a/career-graph-platform/apps/api/internal/service"
)

type fakeService struct {
	healthErr  error
	summary    model.ProfileSummary
	audience   model.Audience
	summaryErr error
	gotToken   string
}

func (f *fakeService) Health(context.Context) error { return f.healthErr }

func (f *fakeService) Summary(_ context.Context, _ string, shareToken string) (model.ProfileSummary, model.Audience, error) {
	f.gotToken = shareToken
	return f.summary, f.audience, f.summaryErr
}

func serve(t *testing.T, svc ProfileService, req *http.Request) (*httptest.ResponseRecorder, string) {
	t.Helper()
	var logs bytes.Buffer
	logger := slog.New(slog.NewJSONHandler(&logs, nil))
	rec := httptest.NewRecorder()
	NewRouter(svc, logger).ServeHTTP(rec, req)
	return rec, logs.String()
}

func TestHealth(t *testing.T) {
	rec, _ := serve(t, &fakeService{}, httptest.NewRequest(http.MethodGet, "/healthz", nil))
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want 200", rec.Code)
	}

	rec, _ = serve(t, &fakeService{healthErr: errors.New("db down")}, httptest.NewRequest(http.MethodGet, "/healthz", nil))
	if rec.Code != http.StatusServiceUnavailable {
		t.Fatalf("status = %d, want 503", rec.Code)
	}
}

func TestProfileSummaryOK(t *testing.T) {
	token := uuid.NewString()
	svc := &fakeService{
		summary:  model.ProfileSummary{Username: "alex_morgan", Pillars: []model.PillarBadge{}},
		audience: model.AudienceShared,
	}
	req := httptest.NewRequest(http.MethodGet, "/v1/profiles/alex_morgan", nil)
	req.Header.Set(ShareTokenHeader, token)

	rec, _ := serve(t, svc, req)
	if rec.Code != http.StatusOK {
		t.Fatalf("status = %d, want 200", rec.Code)
	}
	if svc.gotToken != token {
		t.Errorf("service got token %q, want the header value", svc.gotToken)
	}
	if got := rec.Header().Get("Cache-Control"); got != "private, no-store" {
		t.Errorf("Cache-Control = %q", got)
	}
	if got := rec.Header().Get("X-Audience"); got != "shared" {
		t.Errorf("X-Audience = %q", got)
	}
	var body map[string]any
	if err := json.NewDecoder(rec.Body).Decode(&body); err != nil {
		t.Fatalf("invalid JSON: %v", err)
	}
	if _, present := body["share_token"]; present {
		t.Error("share_token must be omitted when empty")
	}
}

func TestProfileSummaryNotFound(t *testing.T) {
	rec, _ := serve(t, &fakeService{summaryErr: service.ErrNotFound}, httptest.NewRequest(http.MethodGet, "/v1/profiles/nobody", nil))
	if rec.Code != http.StatusNotFound {
		t.Fatalf("status = %d, want 404", rec.Code)
	}
}

func TestProfileSummaryInternalErrorHidesDetails(t *testing.T) {
	rec, _ := serve(t, &fakeService{summaryErr: errors.New("connection refused to 10.0.0.5")}, httptest.NewRequest(http.MethodGet, "/v1/profiles/alex_morgan", nil))
	if rec.Code != http.StatusInternalServerError {
		t.Fatalf("status = %d, want 500", rec.Code)
	}
	body, _ := io.ReadAll(rec.Body)
	if strings.Contains(string(body), "10.0.0.5") {
		t.Errorf("internal error details leaked to the client: %s", body)
	}
}

func TestLogsNeverContainTokens(t *testing.T) {
	token := uuid.NewString()
	req := httptest.NewRequest(http.MethodGet, "/v1/profiles/alex_morgan?share="+token, nil)
	req.Header.Set(ShareTokenHeader, token)
	_, logs := serve(t, &fakeService{summary: model.ProfileSummary{Pillars: []model.PillarBadge{}}, audience: model.AudiencePublic}, req)
	if strings.Contains(logs, token) {
		t.Errorf("token found in logs: %s", logs)
	}
	if !strings.Contains(logs, "/v1/profiles/alex_morgan") {
		t.Errorf("expected the path in logs, got: %s", logs)
	}
}
