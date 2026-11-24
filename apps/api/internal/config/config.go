// Package config reads the API's settings from environment variables.
package config

import (
	"errors"
	"os"
)

// Config holds everything the server needs to start.
type Config struct {
	// DatabaseURL is the PostgreSQL connection string (DATABASE_URL).
	DatabaseURL string
	// Port is the HTTP port the server listens on (API_PORT, default 8080).
	Port string
}

// Load reads the configuration from the environment.
// DATABASE_URL is required; everything else has a default.
func Load() (Config, error) {
	cfg := Config{
		DatabaseURL: os.Getenv("DATABASE_URL"),
		Port:        os.Getenv("API_PORT"),
	}
	if cfg.DatabaseURL == "" {
		return Config{}, errors.New("DATABASE_URL is required")
	}
	if cfg.Port == "" {
		cfg.Port = "8080"
	}
	return cfg, nil
}
