package main

import (
	"context"
	"fmt"
	"net/http"
	"os"
	"time"
)

// The runtime image (distroless) has no shell or curl, so the container
// healthcheck runs the server binary itself: `/server healthcheck`.
// It calls this process's own /healthz (which also pings the database) and
// exits 0 when healthy, 1 otherwise.

func healthURL(port string) string {
	return "http://127.0.0.1:" + port + "/healthz"
}

func checkHealth(ctx context.Context, url string) error {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, url, nil)
	if err != nil {
		return err
	}
	res, err := http.DefaultClient.Do(req)
	if err != nil {
		return err
	}
	defer res.Body.Close()
	if res.StatusCode != http.StatusOK {
		return fmt.Errorf("healthz answered %d", res.StatusCode)
	}
	return nil
}

func runHealthcheck() int {
	port := os.Getenv("API_PORT")
	if port == "" {
		port = "8080"
	}
	ctx, cancel := context.WithTimeout(context.Background(), 3*time.Second)
	defer cancel()
	if err := checkHealth(ctx, healthURL(port)); err != nil {
		fmt.Fprintln(os.Stderr, "unhealthy:", err)
		return 1
	}
	return 0
}
