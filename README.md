# Go Multitenant Application

Aplikasi multitenant yang robust, scalable, high performance, dan mudah di-maintain menggunakan Go dengan Clean Architecture, SOLID principles, dan Domain-Driven Design (DDD).

## 🎯 Fitur Utama

- ✅ Clean Architecture + SOLID + DDD
- ✅ Twelve-Factor App principles
- ✅ High performance dengan sqlc (type-safe SQL)
- ✅ Idiomatic Go dengan minimal dependencies
- ✅ TDD & BDD testing
- ✅ Comprehensive linting
- ✅ Clean code practices

## 📋 Prerequisites

- Go 1.25 atau lebih baru
- PostgreSQL 12+
- Make (optional, untuk build automation)

## 🚀 Quick Start

### 1. Clone Repository

```bash
git clone <repository-url>
cd go-multitenant
```

### 2. Install Dependencies

```bash
go mod download
```

### 3. Setup Environment

```bash
cp .env.example .env
# Edit .env dengan konfigurasi Anda
```

### 4. Setup Database

```bash
# Pastikan PostgreSQL running
# Database (landlord + tenant databases) sudah ada untuk initial setup
# Tidak perlu initial migration - menggunakan existing database
# Untuk future schema changes, gunakan migration tooling (golang-migrate)
# Pastikan schema sudah sesuai dengan sqlc/schema/ files
```

### 5. Generate sqlc Code

```bash
make sqlc-generate
```

### 6. Run Application

```bash
make run
# atau
go run cmd/api/main.go
```

## 📁 Struktur Proyek

```
go-multitenant/
├── cmd/                    # Application entry points
│   ├── api/               # HTTP API server
│   ├── worker/           # Background workers (optional)
│   └── migrate/          # Migration CLI (optional, untuk future)
├── internal/
│   ├── domain/            # Domain layer (business logic)
│   ├── application/       # Application layer (use cases)
│   ├── infrastructure/    # Infrastructure layer (technical)
│   └── presentation/      # Presentation layer (HTTP)
├── migrations/            # Database migration files (untuk future changes)
│   ├── landlord/         # Landlord database migrations
│   └── tenant/           # Tenant database migrations
├── pkg/                   # Shared packages
├── sqlc/                  # SQL queries untuk sqlc
├── tests/                 # Integration tests
├── features/              # BDD tests
└── docs/                  # Documentation
```

Lihat [ARCHITECTURE.md](docs/ARCHITECTURE.md) untuk detail arsitektur.

## 🛠️ Development

### Setup Development Environment

```bash
# Install tools
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest
go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest
go install github.com/onsi/ginkgo/v2/ginkgo@latest
```

### Available Commands

```bash
# Run tests
make test

# Run linter
make lint

# Generate sqlc code
make sqlc-generate

# Run application
make run

# Build binary
make build

# Clean build artifacts
make clean
```

### Development Workflow

1. **TDD**: Write tests first, then implementation
2. **BDD**: Write feature files, then step definitions
3. **Lint**: Run linter before committing
4. **Test**: Run all tests before committing

Lihat [IMPLEMENTATION_GUIDE.md](docs/IMPLEMENTATION_GUIDE.md) untuk detail.

## 📚 Documentation

- [Planning Document](docs/PLANNING.md) - Rencana lengkap proyek
- [Architecture](docs/ARCHITECTURE.md) - Arsitektur aplikasi
- [Technical Specification](docs/TECHNICAL_SPEC.md) - Spesifikasi teknis
- [Implementation Guide](docs/IMPLEMENTATION_GUIDE.md) - Panduan implementasi

## 🧪 Testing

### Unit Tests

```bash
go test ./...
```

### Integration Tests

```bash
go test -tags=integration ./tests/...
```

### BDD Tests

```bash
ginkgo features/
```

## 🔍 Code Quality

### Linting

```bash
# Run all linters
make lint

# Run specific linter
golangci-lint run
```

### Code Formatting

```bash
# Format code
go fmt ./...

# Check formatting
go fmt -d .
```

## 🏗️ Build & Deploy

### Build

```bash
make build
```

### Docker

```bash
docker build -t go-multitenant .
docker run -p 8080:8080 go-multitenant
```

## 📊 Performance

- **Response Time**: < 100ms (95th percentile)
- **Throughput**: > 1000 req/s per instance
- **Database Queries**: < 50ms (95th percentile)

## 🔒 Security

- JWT authentication
- Password hashing (bcrypt/argon2)
- Input validation
- SQL injection prevention (sqlc)
- Tenant isolation

## 📝 License

[Your License Here]

## 👥 Contributors

[Your Team Here]

---

**Status**: Planning Phase  
**Version**: 0.1.0
