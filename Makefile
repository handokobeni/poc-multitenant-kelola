.PHONY: build run test lint sqlc-generate sqlc-compile clean help

# Build binary
build:
	@echo "Building..."
	@go build -o bin/api ./cmd/api

# Run application
run:
	@go run ./cmd/api

# Run all tests
test:
	@go test -v ./...

# Run tests with coverage
test-coverage:
	@go test -v -coverprofile=coverage.out ./...
	@go tool cover -html=coverage.out -o coverage.html

# Run linter
lint:
	@golangci-lint run

# Verify sqlc configuration
sqlc-compile:
	@sqlc compile

# Generate sqlc code
sqlc-generate:
	@sqlc generate

# Tidy dependencies
tidy:
	@go mod tidy

# Clean build artifacts
clean:
	@rm -rf bin/
	@rm -f coverage.out coverage.html

# Format code
fmt:
	@go fmt ./...

# Vet code
vet:
	@go vet ./...

# Run all checks (format, vet, lint, test)
check: fmt vet lint test

# Help
help:
	@echo "Available commands:"
	@echo "  make build          - Build the application"
	@echo "  make run            - Run the application"
	@echo "  make test           - Run tests"
	@echo "  make test-coverage  - Run tests with coverage"
	@echo "  make lint           - Run linter"
	@echo "  make sqlc-compile   - Verify sqlc configuration"
	@echo "  make sqlc-generate  - Generate sqlc code"
	@echo "  make tidy           - Tidy dependencies"
	@echo "  make clean          - Clean build artifacts"
	@echo "  make fmt            - Format code"
	@echo "  make vet            - Vet code"
	@echo "  make check          - Run all checks"
