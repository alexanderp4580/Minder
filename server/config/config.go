// Package config loads process settings. Authentication settings belong to access.
package config

import (
	"fmt"
	"math"
	"path/filepath"
	"strconv"
	"time"
)

type Settings struct {
	AgentTraceDir                                 string
	PromptCache                                   string
	AgentTraceUntil                               time.Time
	Email                                         EmailSettings
	DatabasePath, WebDir, BrandDir, ListenAddr    string
	ModelKey, Model, ModelEndpoint                string
	SerperKey, SerperEndpoint                     string
	MonthlyLimitEUR, USDToEUR                     float64
	FirebaseServiceAccount, FirebaseAndroidConfig string
}

func Load(getenv func(string) string) (Settings, error) {
	value := func(key, fallback string) string {
		if v := getenv(key); v != "" {
			return v
		}
		return fallback
	}
	environment := value("ENV", "production")
	switch environment {
	case "production", "development", "test":
	default:
		return Settings{}, fmt.Errorf("ENV must be production, development or test")
	}
	cfg := Settings{
		DatabasePath:           value("DATABASE_PATH", "minder.db"),
		WebDir:                 value("WEB_DIR", "../app/build/web"),
		BrandDir:               getenv("BRAND_DIR"),
		ListenAddr:             value("LISTEN_ADDR", "127.0.0.1:8080"),
		ModelKey:               getenv("OPENROUTER_API_KEY"),
		Model:                  getenv("MODEL"),
		ModelEndpoint:          getenv("OPENROUTER_URL"),
		SerperKey:              getenv("SERPER_API_KEY"),
		SerperEndpoint:         getenv("SERPER_URL"),
		FirebaseServiceAccount: getenv("FIREBASE_SERVICE_ACCOUNT_JSON"),
		FirebaseAndroidConfig:  getenv("FIREBASE_ANDROID_CONFIG"),
	}
	if environment == "production" && cfg.ModelEndpoint != "" && cfg.ModelEndpoint != "https://openrouter.ai/api/v1/chat/completions" {
		return Settings{}, fmt.Errorf("OPENROUTER_URL cannot override the production endpoint")
	}
	if environment == "production" && cfg.SerperEndpoint != "" && cfg.SerperEndpoint != "https://google.serper.dev" {
		return Settings{}, fmt.Errorf("SERPER_URL cannot override the production endpoint")
	}
	switch cfg.PromptCache = value("PROMPT_CACHE", "off"); cfg.PromptCache {
	case "off", "5m", "1h":
	default:
		return Settings{}, fmt.Errorf("PROMPT_CACHE must be off, 5m or 1h")
	}
	var err error
	cfg.AgentTraceDir = getenv("AGENT_TRACE_DIR")
	traceUntil := getenv("AGENT_TRACE_UNTIL")
	if cfg.AgentTraceDir != "" || traceUntil != "" {
		if !filepath.IsAbs(cfg.AgentTraceDir) || traceUntil == "" {
			return Settings{}, fmt.Errorf("AGENT_TRACE_DIR must be absolute and AGENT_TRACE_UNTIL must be set together")
		}
		cfg.AgentTraceUntil, err = time.Parse(time.RFC3339, traceUntil)
		if err != nil {
			return Settings{}, fmt.Errorf("AGENT_TRACE_UNTIL must be an RFC3339 timestamp")
		}
	}
	cfg.MonthlyLimitEUR, err = positiveNumber(value("MONTHLY_LIMIT_EUR", "5"), "MONTHLY_LIMIT_EUR")
	if err != nil {
		return Settings{}, err
	}
	cfg.USDToEUR, err = positiveNumber(value("USD_TO_EUR", "1"), "USD_TO_EUR")
	if err != nil {
		return Settings{}, err
	}
	cfg.Email, err = LoadEmail(getenv)
	if err != nil {
		return Settings{}, err
	}
	return cfg, nil
}

func positiveNumber(raw, key string) (float64, error) {
	n, err := strconv.ParseFloat(raw, 64)
	if err != nil || n <= 0 || math.IsNaN(n) || math.IsInf(n, 0) {
		return 0, fmt.Errorf("%s must be a finite positive number", key)
	}
	return n, nil
}
