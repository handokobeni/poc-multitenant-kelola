package main

import (
	"fmt"
	"log"
	"os"

	// Import dependencies to ensure they are included in go.mod
	_ "github.com/go-chi/chi/v5"
	_ "github.com/google/uuid"
	_ "github.com/jackc/pgx/v5"
	_ "github.com/joho/godotenv"
	_ "github.com/rs/zerolog"
)

// Version information
const (
	appName    = "Go Multitenant API"
	appVersion = "0.1.0"
)

func main() {
	fmt.Printf("%s v%s\n", appName, appVersion)

	// Get port from environment or use default
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}

	// TODO: Phase 2 - Implement infrastructure layer
	// - Database connection (DBManager)
	// - Configuration loading
	// - Logging setup

	// TODO: Phase 3 - Implement domain layer
	// - Entities
	// - Repository interfaces
	// - Domain services

	// TODO: Phase 4 - Implement application layer
	// - Use cases
	// - DTOs
	// - Application services

	// TODO: Phase 5 - Implement presentation layer
	// - HTTP router (Chi)
	// - Handlers
	// - Middleware (Tenant, Auth, Rate Limiting)

	log.Printf("Server will start on port %s\n", port)
	log.Println("Phase 1 Foundation complete. Ready for Phase 2 implementation.")
}
