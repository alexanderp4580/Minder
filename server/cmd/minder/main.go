package main

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"net"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"
	_ "time/tzdata"

	"github.com/alexanderp4580/Minder/server/access"
	"github.com/alexanderp4580/Minder/server/api"
	"github.com/alexanderp4580/Minder/server/assistant"
	"github.com/alexanderp4580/Minder/server/capture"
	"github.com/alexanderp4580/Minder/server/command"
	"github.com/alexanderp4580/Minder/server/config"
	"github.com/alexanderp4580/Minder/server/conversation"
	"github.com/alexanderp4580/Minder/server/mailauth"
	"github.com/alexanderp4580/Minder/server/mailfiles"
	"github.com/alexanderp4580/Minder/server/mailparse"
	"github.com/alexanderp4580/Minder/server/openrouter"
	"github.com/alexanderp4580/Minder/server/push"
	"github.com/alexanderp4580/Minder/server/reminder"
	"github.com/alexanderp4580/Minder/server/serper"
	"github.com/alexanderp4580/Minder/server/store"
)

func main() {
	logger, err := newLogger(os.Getenv, os.Stderr)
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
	slog.SetDefault(logger)
	if err := run(logger); err != nil {
		slog.Error("startup or run failed", "error", err)
		os.Exit(1)
	}
}

// openStore opens the database and schedules event start notifications before any worker runs.
func openStore(path string) (*store.Store, error) {
	database, err := store.Open(path)
	if err != nil {
		return nil, errors.New("Database could not open")
	}
	if _, err = database.ScheduleEventStarts(time.Now()); err != nil {
		_ = database.Close() // Store.Close logs shutdown errors.
		return nil, err
	}
	return database, nil
}

func run(logger *slog.Logger) error {
	settings, err := config.Load(os.Getenv)
	if err != nil {
		return err
	}
	authentication, err := access.FromEnvironment(os.Getenv)
	if err != nil {
		return err
	}
	authMode := os.Getenv("AUTH_MODE")
	if authMode == "" {
		authMode = "cloudflare"
	}
	logStartup(logger, settings, authMode)
	if authentication == nil {
		slog.Warn("authentication is disabled (development or test mode)")
	}
	database, err := openStore(settings.DatabasePath)
	if err != nil {
		return err
	}
	defer func() { _ = database.Close() }() // Store.Close logs shutdown errors.
	commands := command.New(database)
	model := &openrouter.Client{Key: settings.ModelKey, Model: settings.Model, URL: settings.ModelEndpoint, Cache: settings.PromptCache}
	model.Trace, err = openrouter.NewTrace(settings.AgentTraceDir, settings.AgentTraceUntil)
	if err != nil {
		return err
	}
	assistantService := assistant.New(database, model, settings.MonthlyLimitEUR, settings.USDToEUR)
	if settings.SerperKey != "" {
		assistantService.WithLookups(&serper.Client{Key: settings.SerperKey, URL: settings.SerperEndpoint})
	}
	// Sources read for the agent: forwarded email when email is on, and pasted chat text always.
	var files capture.Files
	if settings.Email.Enabled {
		stored, e := mailfiles.New(settings.Email.SourceDir)
		if e != nil {
			return errors.New("Email source storage is unavailable")
		}
		files = stored
	}
	emailService := capture.New(database, files)
	if model.Trace != nil {
		emailService.Diagnostics = model.RecordDiagnostic
	}
	assistantService.WithSources(emailService)
	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()
	messages := conversation.New(ctx, database, assistantService, commands)
	defer messages.Close()
	reminders := reminder.New(database)
	handler := api.New(database, commands, messages, reminders, authentication, settings.WebDir)
	handler.Branding = settings.BrandDir
	srv := &http.Server{
		Addr:              settings.ListenAddr,
		Handler:           handler,
		ReadHeaderTimeout: 10 * time.Second,
		IdleTimeout:       60 * time.Second,
		MaxHeaderBytes:    1 << 16,
		ErrorLog:          slog.NewLogLogger(logger.Handler(), slog.LevelError),
	}
	worker := &reminder.Worker{Repository: database, Scheduler: reminders}
	if settings.Email.Enabled {
		verifier, e := mailauth.FromEnvironment(os.Getenv)
		if e != nil {
			return e
		}
		emailService.Parser = &mailparse.Parser{}
		handler.EmailVerifier = verifier
		handler.EmailIngestor = emailService
		handler.Captures = emailService
		slog.Info("email capture configured", "enabled", true)
	}
	if raw := settings.FirebaseServiceAccount; raw != "" {
		sender, err := push.NewFCM(raw)
		if err != nil {
			return errors.New("Firebase service account configuration is invalid")
		}
		worker.Sender = sender
		emailService.Sender = sender
		slog.Info("firebase push configured", "project_id", sender.ProjectID)
		pushConfig, err := api.ParsePushConfig(settings.FirebaseAndroidConfig)
		if err != nil || pushConfig == nil || pushConfig.ProjectID != sender.ProjectID {
			return errors.New("Firebase Android configuration is invalid")
		}
		handler.PushConfig = pushConfig
	} else {
		slog.Warn("firebase push is not configured; reminders remain available in chat")
	}
	listener, err := net.Listen("tcp", srv.Addr)
	if err != nil {
		return err
	}
	slog.Info("Minder listening", "addr", listener.Addr().String())
	workers := []func(context.Context){worker.Run}
	if settings.Email.Enabled {
		workers = append(workers, emailService.Run)
	}
	return serve(ctx, srv, listener, func(ctx context.Context) { runWorkers(ctx, workers...) })
}
