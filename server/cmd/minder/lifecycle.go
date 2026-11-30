package main

import (
	"context"
	"errors"
	"log/slog"
	"net"
	"net/http"
	"sync"
	"time"
)

// serve owns the HTTP and worker lifetimes. Storage closes after both return.
func serve(parent context.Context, server *http.Server, listener net.Listener, worker func(context.Context)) error {
	ctx, cancel := context.WithCancel(parent)
	defer cancel()
	server.BaseContext = func(net.Listener) context.Context { return ctx }
	workerDone := make(chan struct{})
	go func() {
		defer close(workerDone)
		worker(ctx)
		slog.Info("background worker stopped")
	}()
	serverDone := make(chan error, 1)
	go func() { serverDone <- server.Serve(listener) }()
	var err error
	select {
	case err = <-serverDone:
		slog.Error("http server stopped unexpectedly", "error", err)
		cancel()
		if closeErr := server.Close(); closeErr != nil {
			slog.Warn("http close failed", "error", closeErr)
		}
	case <-ctx.Done():
		slog.Info("shutdown requested", "grace_s", 10)
		started := time.Now()
		timeout, stop := context.WithTimeout(context.Background(), 10*time.Second)
		err = server.Shutdown(timeout)
		stop()
		if err != nil {
			slog.Warn("graceful shutdown failed; closing connections", "error", err, "waited_ms", time.Since(started).Milliseconds())
			if closeErr := server.Close(); closeErr != nil {
				slog.Warn("http close failed", "error", closeErr)
			}
		}
		serveErr := <-serverDone
		if !errors.Is(serveErr, http.ErrServerClosed) {
			err = errors.Join(err, serveErr)
		}
		slog.Info("http server stopped", "waited_ms", time.Since(started).Milliseconds())
	}
	cancel()
	<-workerDone
	if errors.Is(err, http.ErrServerClosed) {
		return nil
	}
	return err
}

func runWorkers(ctx context.Context, workers ...func(context.Context)) {
	var group sync.WaitGroup
	for _, worker := range workers {
		group.Add(1)
		go func(run func(context.Context)) { defer group.Done(); run(ctx) }(worker)
	}
	group.Wait()
}
