package api

import (
	"context"
	"fmt"
	"time"

	"github.com/gofiber/fiber/v3"
)

const (
	readTimeout     = 30 * time.Second
	writeTimeout    = 30 * time.Second
	idleTimeout     = 2 * time.Minute
	shutdownTimeout = 10 * time.Second
)

// Serve answers requests until ctx is cancelled, then lets the ones in flight finish.
func Serve(ctx context.Context, addr string, router *fiber.App) error {
	err := router.Listen(addr, fiber.ListenConfig{
		GracefulContext:       ctx,
		ShutdownTimeout:       shutdownTimeout,
		ListenerNetwork:       "tcp",
		DisableStartupMessage: true,
	})
	if err != nil {
		return fmt.Errorf("serve the API: %w", err)
	}
	return nil
}
