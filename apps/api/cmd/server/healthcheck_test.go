package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestCheckHealth(t *testing.T) {
	ok := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path != "/healthz" {
			t.Errorf("path = %q, want /healthz", r.URL.Path)
		}
		w.WriteHeader(http.StatusOK)
	}))
	defer ok.Close()
	if err := checkHealth(context.Background(), ok.URL+"/healthz"); err != nil {
		t.Errorf("healthy server: unexpected error %v", err)
	}

	down := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, _ *http.Request) {
		w.WriteHeader(http.StatusServiceUnavailable)
	}))
	defer down.Close()
	if err := checkHealth(context.Background(), down.URL+"/healthz"); err == nil {
		t.Error("503: expected an error, got nil")
	}

	gone := httptest.NewServer(http.NotFoundHandler())
	gone.Close()
	if err := checkHealth(context.Background(), gone.URL+"/healthz"); err == nil {
		t.Error("unreachable server: expected an error, got nil")
	}
}

func TestHealthURL(t *testing.T) {
	if got := healthURL("9090"); got != "http://127.0.0.1:9090/healthz" {
		t.Errorf("healthURL = %q", got)
	}
}
