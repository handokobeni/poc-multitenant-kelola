# Dokumentasi Planning - Rewrite Aplikasi Multitenant ke Go

## 1. Overview

Dokumen ini menjelaskan rencana lengkap untuk rewrite aplikasi multitenant dari Laravel ke Go dengan fokus pada:
- **Robust**: Aplikasi yang tahan terhadap error dan failure
- **Scalable**: Dapat menangani peningkatan beban dengan mudah
- **High Performance**: Optimasi untuk kecepatan dan efisiensi
- **Maintainable**: Mudah dibaca, dipahami, dan di-maintain

## 2. Arsitektur

### 2.1 Clean Architecture + SOLID + DDD

#### Struktur Layer

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                        │
│  HTTP Handlers (Chi Router) | gRPC (Optional)                │
│  - Request/Response DTOs                                     │
│  - Input Validation                                          │
│  - Error Response Formatting                                 │
└─────────────────────────────────────────────────────────────┘
                            │ depends on
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                    Application Layer                         │
│  Use Cases | Commands | Queries (CQRS)                       │
│  - Application Services                                       │
│  - DTOs (Data Transfer Objects)                              │
│  - Command/Query Handlers                                     │
│  - Input/Output Mapping                                       │
└─────────────────────────────────────────────────────────────┘
                            │ depends on
                            ▼
┌─────────────────────────────────────────────────────────────┐
│                      Domain Layer                             │
│  Business Logic | Core Domain                                │
│  - Entities (Aggregate Roots)                                 │
│  - Value Objects                                             │
│  - Domain Services                                            │
│  - Domain Events                                              │
│  - Repository Interfaces (Abstractions)                      │
│  - Domain Exceptions                                          │
└─────────────────────────────────────────────────────────────┘
                            ▲ implements
                            │
┌─────────────────────────────────────────────────────────────┐
│                  Infrastructure Layer                         │
│  Technical Implementation                                     │
│  - Repository Implementations (sqlc)                          │
│  - Database Connection (pgx/v5)                               │
│  - Cache (Redis - optional)                                  │
│  - Message Queue (RabbitMQ - optional)                       │
│  - External Services (AWS S3, Mailgun, etc.)                 │
│  - Event Bus Implementation                                   │
└─────────────────────────────────────────────────────────────┘
```

#### Prinsip SOLID yang Diterapkan

1. **Single Responsibility Principle (SRP)**
   - Setiap package/struct hanya punya satu alasan untuk berubah
   - Contoh: `TenantRepository` hanya handle persistence, `TenantService` hanya handle business logic

2. **Open/Closed Principle (OCP)**
   - Open for extension, closed for modification
   - Menggunakan interfaces untuk extension tanpa mengubah existing code

3. **Liskov Substitution Principle (LSP)**
   - Implementasi repository bisa di-substitute tanpa breaking code
   - Interface contracts yang jelas

4. **Interface Segregation Principle (ISP)**
   - Interface kecil dan spesifik
   - Tidak memaksa implementasi method yang tidak digunakan

5. **Dependency Inversion Principle (DIP)**
   - Domain layer tidak bergantung pada infrastructure
   - Dependency mengarah ke dalam (inward)

#### DDD Patterns

1. **Entities**: Objek dengan identity (Tenant, User, Role)
2. **Value Objects**: Immutable objects tanpa identity (Email, Subdomain, Money)
3. **Aggregates**: Cluster of entities dengan consistency boundary
4. **Aggregate Roots**: Entry point untuk akses aggregate
5. **Domain Events**: Event yang terjadi di domain
6. **Repositories**: Abstraksi untuk persistence
7. **Domain Services**: Business logic yang tidak cocok di entity
8. **Bounded Contexts**: Batas domain yang jelas

### 2.2 Struktur Direktori

```
go-multitenant/
├── cmd/
│   ├── api/                    # HTTP API Server
│   │   └── main.go
│   ├── worker/                 # Background Workers (optional)
│   │   └── main.go
│   └── migrate/                # Migration CLI (optional, untuk future)
│       └── main.go
│
├── internal/
│   ├── domain/                 # DOMAIN LAYER (Core Business Logic)
│   │   ├── tenant/
│   │   │   ├── entity.go       # Tenant Entity (Aggregate Root)
│   │   │   ├── value_object.go # Subdomain, Domain Value Objects
│   │   │   ├── repository.go   # Repository Interface
│   │   │   ├── service.go      # Domain Service Interface
│   │   │   └── events.go       # Domain Events
│   │   ├── user/
│   │   │   ├── entity.go
│   │   │   ├── value_object.go
│   │   │   ├── repository.go
│   │   │   └── events.go
│   │   ├── permission/
│   │   │   ├── entity.go
│   │   │   ├── repository.go
│   │   │   └── service.go
│   │   └── shared/
│   │       ├── aggregate_root.go
│   │       ├── domain_event.go
│   │       ├── entity.go
│   │       └── value_object.go
│   │
│   ├── application/            # APPLICATION LAYER (Use Cases)
│   │   ├── tenant/
│   │   │   ├── dto.go          # Data Transfer Objects
│   │   │   ├── create_tenant.go
│   │   │   ├── update_tenant.go
│   │   │   ├── get_tenant.go
│   │   │   ├── list_tenants.go
│   │   │   └── service.go     # Application Service
│   │   ├── user/
│   │   │   ├── dto.go
│   │   │   ├── create_user.go
│   │   │   └── service.go
│   │   └── shared/
│   │       ├── command.go
│   │       ├── query.go
│   │       └── handler.go
│   │
│   ├── infrastructure/         # INFRASTRUCTURE LAYER
│   │   ├── persistence/
│   │   │   ├── postgres/
│   │   │   │   ├── db.go       # Database connection
│   │   │   │   ├── tenant_repository.go
│   │   │   │   ├── user_repository.go
│   │   │   │   └── queries/    # sqlc generated code
│   │   │   │       ├── models.go
│   │   │   │       └── tenant.sql.go
│   │   │   └── cache/
│   │   │       └── redis.go    # Optional
│   │   ├── messaging/
│   │   │   ├── event_bus.go    # Interface
│   │   │   └── in_memory/
│   │   │       └── event_bus.go # Simple implementation
│   │   ├── external/
│   │   │   ├── aws/
│   │   │   │   ├── s3.go
│   │   │   │   └── cognito.go
│   │   │   └── mailgun/
│   │   │       └── email.go
│   │   └── config/
│   │       └── config.go
│   │
│   └── presentation/            # PRESENTATION LAYER
│       ├── http/
│       │   ├── handlers/
│       │   │   ├── tenant_handler.go
│       │   │   └── user_handler.go
│       │   ├── middleware/
│       │   │   ├── tenant.go
│       │   │   ├── auth.go
│       │   │   ├── logger.go
│       │   │   ├── recovery.go
│       │   │   └── error_handler.go
│       │   ├── router.go
│       │   └── server.go
│       └── grpc/                # Optional
│
├── pkg/                         # Shared Packages (Reusable)
│   ├── errors/
│   │   └── errors.go
│   ├── logger/
│   │   └── logger.go
│   ├── validator/
│   │   └── validator.go
│   └── context/
│       └── context.go
│
├── sqlc/                        # SQL Queries untuk sqlc
│   ├── schema/                  # Database Schema (reference only)
│   │   ├── tenants.sql
│   │   └── users.sql
│   └── queries/                 # SQL Queries
│       ├── tenant.sql
│       └── user.sql
│
├── tests/                       # Integration Tests
│   ├── integration/
│   │   └── tenant_test.go
│   └── fixtures/
│       └── testdata.sql
│
├── features/                    # BDD Tests (Ginkgo/Gomega)
│   └── tenant.feature
│
├── scripts/                     # Build & Deploy Scripts
│   ├── build.sh
│   └── lint.sh
│
├── .github/
│   └── workflows/
│       └── ci.yml
│
├── .golangci.yml               # Linter Configuration
├── sqlc.yaml                    # sqlc Configuration
├── Makefile
├── go.mod
├── go.sum
└── README.md
```

## 3. Twelve-Factor App Principles

### 3.1 Codebase
- **Satu codebase, banyak deployment**: Satu repository untuk semua environment
- **Version Control**: Git dengan branching strategy yang jelas

### 3.2 Dependencies
- **Explicit dependencies**: `go.mod` dan `go.sum` untuk dependency management
- **No implicit dependencies**: Semua dependencies dideklarasikan

### 3.3 Config
- **Environment variables**: Konfigurasi melalui environment variables
- **No hardcoded config**: Semua config dari environment
- **Config management**: Package `internal/infrastructure/config`

### 3.4 Backing Services
- **Treat as attached resources**: Database, cache, queue sebagai attached resources
- **Swappable**: Bisa swap implementation tanpa code change

### 3.5 Build, Release, Run
- **Strict separation**: Build, release, run stages terpisah
- **Build**: `go build` menghasilkan binary
- **Release**: Binary + config = release
- **Run**: Execute binary

### 3.6 Processes
- **Stateless processes**: Aplikasi stateless, state di database/cache
- **Share nothing**: Tidak ada shared state antar processes

### 3.7 Port Binding
- **Self-contained**: Aplikasi bind ke port sendiri
- **No web server dependency**: Aplikasi adalah server

### 3.8 Concurrency
- **Process model**: Scale via process model (horizontal scaling)
- **Goroutines**: Gunakan goroutines untuk concurrency internal

### 3.9 Disposability
- **Fast startup/shutdown**: Graceful shutdown dengan context timeout
- **Crash-only design**: Handle crashes gracefully

### 3.10 Dev/Prod Parity
- **Minimize gaps**: Dev dan prod environment mirip
- **Docker**: Gunakan Docker untuk consistency

### 3.11 Logs
- **Treat as event streams**: Logs sebagai event streams
- **Structured logging**: JSON format untuk logs
- **No file writing**: Logs ke stdout/stderr

### 3.12 Admin Processes
- **Run as one-off processes**: Seed, cleanup, dll sebagai one-off processes (jika diperlukan)
- **Same environment**: Run di environment yang sama dengan app
- **Database migrations**: Initial setup menggunakan existing database, future changes dengan migration tooling

## 4. Technology Stack

### 4.1 Core
- **Go 1.25+**: Latest stable version
- **Standard Library**: Maksimal penggunaan standard library

### 4.2 HTTP Router
- **chi**: Lightweight, idiomatic HTTP router
- **Minimal dependencies**: Hanya yang diperlukan

### 4.3 Database
- **pgx/v5**: PostgreSQL driver (high performance)
- **sqlc**: Type-safe SQL code generation
- **No ORM**: Direct SQL untuk performance
- **Multi-Database Architecture**: 
  - **Landlord Database**: Database utama untuk users dan corporates
  - **Tenant Databases**: Setiap tenant memiliki database terpisah
  - **Context Switching**: Middleware untuk switch database berdasarkan `X-Tenant-Id` header

### 4.4 Testing
- **testing**: Standard library testing
- **testify**: Assertions dan mocks
- **Ginkgo/Gomega**: BDD testing framework
- **httptest**: HTTP testing

### 4.5 Code Quality
- **golangci-lint**: Comprehensive linter
- **go fmt**: Code formatting
- **go vet**: Static analysis
- **go mod tidy**: Dependency management

### 4.6 Optional (Jika Diperlukan)
- **zerolog**: Structured logging (jika standard log tidak cukup)
- **golang-migrate/migrate**: Database migration tooling (untuk future schema changes)
- **redis**: Caching (jika diperlukan)
- **rabbitmq**: Message queue (jika diperlukan)

## 5. Database Strategy dengan sqlc

### 5.1 Multi-Tenant Database Architecture

**Arsitektur Database:**
- **Landlord Database** (`landlord`):
  - Tabel `users`: Semua user data (id, name, email, phone, password, photo, address, status, created_at, updated_at, sub)
  - Tabel `corporates`: Mapping tenant ID → database name (id, name, domain, database, logo, address, status, ...)
  
- **Tenant Databases** (dynamic, per tenant):
  - Nama database tersimpan di kolom `database` tabel `corporates`
  - Tabel `employee`: Employee data per tenant (reference ke `users` di landlord)
  - Tabel lain sesuai kebutuhan tenant

**Tenant Context Switching:**
1. Request header `X-Tenant-Id` (UUID dari tabel corporates.id)
2. Query `corporates` table di landlord database
3. Ambil kolom `database` untuk mendapatkan nama database tenant
4. Switch connection ke tenant database tersebut
5. Handler menggunakan connection yang sesuai

**Connection Management:**
- Landlord connection: Persistent connection pool
- Tenant connections: Connection pool per tenant database (cached)
- Auto-create connection pool saat pertama kali diakses

**Important Notes:**
- ✅ **Menggunakan existing database**: Tidak ada migration files
- ✅ **sqlc schema files hanya untuk reference**: Digunakan oleh sqlc untuk generate code, bukan untuk create table
- ✅ **Database schema sudah ada**: Pastikan database (landlord + tenant databases) sudah setup sebelumnya

### 5.2 sqlc Configuration

```yaml
# sqlc.yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "sqlc/queries"
    schema: "sqlc/schema"
    gen:
      go:
        package: "queries"
        out: "internal/infrastructure/persistence/postgres/queries"
        sql_package: "pgx/v5"
        emit_interface: true
        emit_json_tags: true
        emit_prepared_queries: true
        emit_exact_table_names: false
        emit_empty_slices: true
```

### 5.2 Query Strategy

1. **Prepared Statements**: Otomatis oleh sqlc untuk performance
2. **Type Safety**: Compile-time checking untuk queries
3. **SQL First**: SQL queries terpisah, mudah di-review
4. **No N+1 Queries**: Batch queries untuk multiple records
5. **Indexing**: Optimize queries dengan proper indexes

### 5.3 Connection Pooling

- **pgxpool**: Connection pooling built-in
- **Configurable**: Max connections, idle timeout, dll
- **Health checks**: Periodic health checks

## 6. Testing Strategy (TDD & BDD)

### 6.1 Test Pyramid

```
        /\
       /  \      E2E Tests (Few)
      /____\     
     /      \    Integration Tests (Some)
    /________\  
   /          \  Unit Tests (Many)
  /____________\
```

### 6.2 Unit Tests (TDD)

- **Location**: `*_test.go` di setiap package
- **Coverage**: Target 80%+ untuk domain dan application layer
- **Mocking**: Interface-based mocking
- **Fast**: Harus cepat (< 1 detik untuk semua unit tests)

### 6.3 Integration Tests

- **Location**: `tests/integration/`
- **Database**: Test dengan real database (test container atau test DB)
- **Scope**: Test repository implementations dan use cases
- **Cleanup**: Setup dan teardown untuk setiap test

### 6.4 BDD Tests

- **Framework**: Ginkgo + Gomega
- **Location**: `features/`
- **Format**: Gherkin syntax
- **Scope**: End-to-end scenarios

### 6.5 Test Structure

```go
// Unit Test Example
func TestTenant_Activate(t *testing.T) {
    tests := []struct {
        name    string
        tenant  *tenant.Tenant
        wantErr bool
    }{
        {
            name:    "successful activation",
            tenant:  createTestTenant(),
            wantErr: false,
        },
        // ... more test cases
    }
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            err := tt.tenant.Activate()
            if (err != nil) != tt.wantErr {
                t.Errorf("Activate() error = %v, wantErr %v", err, tt.wantErr)
            }
        })
    }
}
```

## 7. Code Quality & Linting

### 7.1 Linters

1. **golangci-lint**: Comprehensive linter collection
2. **go fmt**: Code formatting
3. **go vet**: Static analysis
4. **staticcheck**: Advanced static analysis
5. **ineffassign**: Detect ineffectual assignments
6. **misspell**: Find misspellings
7. **gosec**: Security issues

### 7.2 golangci-lint Configuration

```yaml
# .golangci.yml
linters:
  enable:
    - errcheck
    - gosimple
    - govet
    - ineffassign
    - staticcheck
    - unused
    - gofmt
    - goimports
    - misspell
    - gosec
    - gocritic
    - revive

linters-settings:
  errcheck:
    check-type-assertions: true
    check-blank: true
  gosec:
    severity: medium
  gocritic:
    enabled-tags:
      - diagnostic
      - experimental
      - opinionated
      - performance
      - style

issues:
  exclude-use-default: false
  max-issues-per-linter: 0
  max-same-issues: 0
```

### 7.3 Pre-commit Hooks

- **go fmt**: Format code sebelum commit
- **go vet**: Check errors sebelum commit
- **golangci-lint**: Run linter sebelum commit
- **go test**: Run tests sebelum commit

### 7.4 CI/CD Pipeline

- **Lint**: Run linter pada setiap PR
- **Test**: Run semua tests
- **Build**: Build binary untuk multiple platforms
- **Security**: Scan dependencies untuk vulnerabilities

## 8. Clean Code Principles

### 8.1 Naming Conventions

- **Packages**: Lowercase, single word, clear purpose
- **Exported**: PascalCase untuk exported
- **Unexported**: camelCase untuk unexported
- **Interfaces**: Nama interface biasanya verb (Reader, Writer) atau dengan suffix -er
- **Constants**: PascalCase untuk exported, camelCase untuk unexported

### 8.2 Function Design

- **Small functions**: Satu fungsi, satu tanggung jawab
- **Max parameters**: Maksimal 3-4 parameters, gunakan struct jika lebih
- **Return early**: Early returns untuk mengurangi nesting
- **Error handling**: Explicit error handling, tidak ignore errors

### 8.3 Code Organization

- **Package structure**: Logical grouping
- **Dependencies**: Minimize dependencies
- **Imports**: Organize imports (standard, third-party, local)
- **Comments**: Document exported functions, types, packages

### 8.4 Error Handling

- **Explicit errors**: Tidak ignore errors
- **Error wrapping**: Gunakan `fmt.Errorf` dengan `%w` untuk wrapping
- **Custom errors**: Domain-specific errors
- **Error context**: Tambahkan context yang meaningful

### 8.5 Idiomatic Go

- **Zero values**: Gunakan zero values yang meaningful
- **Interfaces**: Small interfaces, compose jika perlu
- **Composition**: Prefer composition over inheritance
- **Concurrency**: Gunakan goroutines dan channels dengan benar
- **Context**: Gunakan context untuk cancellation dan timeout

## 9. Performance Optimization

### 9.1 Database

- **Connection pooling**: Proper pool configuration
- **Prepared statements**: Otomatis oleh sqlc
- **Query optimization**: Indexes, query analysis
- **Batch operations**: Batch inserts/updates
- **Read replicas**: Untuk read-heavy workloads

### 9.2 Caching Strategy

- **Cache layers**: 
  - L1: In-memory (map dengan sync.RWMutex)
  - L2: Redis (optional)
- **Cache keys**: Consistent naming
- **TTL**: Appropriate TTL untuk setiap data
- **Invalidation**: Proper cache invalidation

### 9.3 HTTP Server

- **Connection limits**: Max connections configuration
- **Timeouts**: Read, write, idle timeouts
- **Keep-alive**: Enable keep-alive connections
- **Compression**: gzip compression untuk responses

### 9.4 Concurrency

- **Goroutines**: Gunakan dengan bijak, jangan leak
- **Worker pools**: Untuk background processing
- **Rate limiting**: Per-tenant rate limiting
- **Circuit breaker**: Untuk external services

## 10. Security

### 10.1 Authentication

- **JWT**: Token-based authentication
- **Password hashing**: bcrypt atau argon2
- **Token expiration**: Short-lived tokens
- **Refresh tokens**: Untuk long-lived sessions

### 10.2 Authorization

- **RBAC**: Role-Based Access Control
- **Permission checks**: Di setiap endpoint
- **Tenant isolation**: Strict tenant isolation

### 10.3 Input Validation

- **Validation**: Validate semua input
- **Sanitization**: Sanitize user input
- **SQL injection**: Prevention via sqlc (prepared statements)
- **XSS**: Output encoding

### 10.4 Security Headers

- **CORS**: Proper CORS configuration
- **CSRF**: CSRF protection
- **Security headers**: X-Frame-Options, X-Content-Type-Options, dll

## 11. Observability

### 11.1 Logging

- **Structured logging**: JSON format
- **Log levels**: Debug, Info, Warn, Error
- **Context**: Request ID, tenant ID, user ID
- **Performance**: Log slow queries, requests

### 11.2 Metrics

- **Request metrics**: Count, duration, error rate
- **Business metrics**: Tenant count, user count, dll
- **System metrics**: CPU, memory, goroutines

### 11.3 Tracing

- **Request tracing**: Trace ID untuk setiap request
- **Distributed tracing**: Jika menggunakan microservices

## 12. Deployment Strategy

### 12.1 Containerization

- **Docker**: Multi-stage builds
- **Minimal image**: Alpine-based images
- **Non-root user**: Run sebagai non-root user

### 12.2 Orchestration

- **Kubernetes**: Untuk production
- **Health checks**: Liveness dan readiness probes
- **Resource limits**: CPU dan memory limits
- **Auto-scaling**: Horizontal pod autoscaling

### 12.3 Configuration

- **Environment variables**: Semua config via env vars
- **Secrets management**: 
  - **Local**: `.env` file dengan godotenv
  - **Production**: External secret manager (Google Secret Manager / HashiCorp Vault)
  - **Fallback**: Kubernetes secrets atau environment variables
- **Config validation**: Validate config pada startup
- **Secret rotation**: Support secret rotation dengan caching dan versioning
- **Database connections**:
  - **Landlord DB**: Required, selalu connected (pool: 20 connections untuk default max_connections=100)
  - **Tenant DBs**: Dynamic, connection pool per tenant (cached, **3 connections per tenant** - sangat kecil!)
  - **Connection limits** (untuk PostgreSQL default max_connections=100):
    - Max connections landlord: 20
    - Max connections per tenant database: **3** (bukan 10!)
    - Max total connections: **80** (buffer 20 untuk admin/backup)
    - Max tenant pools: **20** (20 × 3 + 20 = 80)
  - **⚠️ CRITICAL**: PostgreSQL default `max_connections = 100` adalah **GLOBAL LIMIT untuk seluruh instance**
  - **Single instance consideration**: Semua databases (landlord + tenants) di satu PostgreSQL instance
  - **Connection pooling strategy**: Very small pools per tenant (3 connections) untuk support lebih banyak tenants
  - **Auto-cleanup**: Unused tenant pools cleaned up after 30 minutes idle
  - **Production recommendation**:
    - Increase PostgreSQL `max_connections` ke 200-300, ATAU
    - Gunakan **PgBouncer** untuk connection multiplexing (HIGHLY RECOMMENDED)

## 13. Migration Plan

### Phase 1: Foundation (Week 1-2)
1. Setup project structure
2. Setup tooling (sqlc, linter, dll)
3. Setup CI/CD
4. Analisis existing database schema (landlord + tenant databases)
5. Buat schema reference files di `sqlc/schema/` (untuk sqlc code generation)
6. Buat SQL queries untuk sqlc

### Phase 2: Domain Layer (Week 2-3)
1. Implementasi entities
2. Implementasi value objects
3. Implementasi domain events
4. Implementasi repository interfaces
5. Unit tests untuk domain layer

### Phase 3: Infrastructure Layer (Week 3-4)
1. Sync schema reference files dengan existing database
2. Generate sqlc code dari schema reference
3. Implementasi repository menggunakan generated code
4. Setup database connection (landlord + tenant)
5. **Implementasi resilience patterns:**
   - Circuit breaker untuk tenant databases
   - Rate limiter per tenant
   - Connection pool dengan proper limits
6. Integration tests untuk repository

### Phase 4: Application Layer (Week 4-5)
1. Implementasi use cases
2. Implementasi DTOs
3. Implementasi application services
4. **Implementasi caching layer:**
   - L1 cache (in-memory) untuk corporate/tenant lookup
   - Cache invalidation strategy
5. Unit tests untuk use cases

### Phase 5: Presentation Layer (Week 5-6)
1. Setup Chi router
2. Implementasi handlers
3. Implementasi middleware:
   - Tenant middleware
   - Auth middleware
   - **Rate limiting middleware**
   - **Metrics middleware**
4. **Implementasi health check endpoints:**
   - `/health` - basic liveness
   - `/health/ready` - readiness
   - `/health/detailed` - comprehensive (internal)
5. Integration tests untuk API

### Phase 6: Testing & Optimization (Week 6-7)
1. BDD tests
2. **Performance testing** (lihat Phase 6A)
3. Security audit
4. Code review

### Phase 6A: Load Testing (Week 6-7) ⚡ NEW
**Tujuan:** Validasi performance targets dan identifikasi bottlenecks

#### 6A.1 Load Testing Tools
- **k6** (recommended) - Modern, scriptable load testing tool
- **wrk** - HTTP benchmarking tool
- **vegeta** - HTTP load testing tool

#### 6A.2 Test Scenarios

| Scenario | Description | Target |
|----------|-------------|--------|
| **Baseline** | Single tenant, steady load | < 100ms p95 |
| **Multi-tenant** | 10 tenants concurrent | < 100ms p95 |
| **Spike** | Sudden traffic increase | Graceful degradation |
| **Soak** | Extended duration (1 hour) | No memory leaks |
| **Stress** | Beyond capacity | Circuit breaker activation |

#### 6A.3 Load Test Script Example (k6)

```javascript
// load_test.js
import http from 'k6/http';
import { check, sleep } from 'k6';
import { Rate } from 'k6/metrics';

const errorRate = new Rate('errors');

export const options = {
    stages: [
        { duration: '2m', target: 100 },  // Ramp up
        { duration: '5m', target: 100 },  // Steady state
        { duration: '2m', target: 200 },  // Spike
        { duration: '5m', target: 200 },  // Sustained high load
        { duration: '2m', target: 0 },    // Ramp down
    ],
    thresholds: {
        http_req_duration: ['p(95)<100'], // 95% requests < 100ms
        errors: ['rate<0.01'],             // Error rate < 1%
    },
};

const TENANT_IDS = [
    '550e8400-e29b-41d4-a716-446655440001',
    '550e8400-e29b-41d4-a716-446655440002',
    // ... more tenant IDs
];

export default function () {
    const tenantId = TENANT_IDS[Math.floor(Math.random() * TENANT_IDS.length)];

    const res = http.get('http://localhost:8080/api/v1/employees', {
        headers: {
            'X-Tenant-Id': tenantId,
            'Authorization': 'Bearer <token>',
        },
    });

    check(res, {
        'status is 200': (r) => r.status === 200,
        'response time < 100ms': (r) => r.timings.duration < 100,
    });

    errorRate.add(res.status !== 200);

    sleep(0.1); // 100ms between requests
}
```

#### 6A.4 Metrics to Collect

| Metric | Target | Alert Threshold |
|--------|--------|-----------------|
| Response time (p50) | < 50ms | > 80ms |
| Response time (p95) | < 100ms | > 150ms |
| Response time (p99) | < 200ms | > 300ms |
| Throughput | > 1000 req/s | < 800 req/s |
| Error rate | < 0.1% | > 1% |
| Connection pool utilization | < 80% | > 90% |
| Memory usage | Stable | Growing trend |

#### 6A.5 Load Testing Checklist

- [ ] Setup test environment (separate from production)
- [ ] Create realistic test data (multiple tenants, users)
- [ ] Run baseline tests (single tenant)
- [ ] Run multi-tenant tests (10, 20, 50 tenants)
- [ ] Run spike tests (sudden load increase)
- [ ] Run soak tests (1 hour continuous load)
- [ ] Run stress tests (beyond expected capacity)
- [ ] Document results and bottlenecks
- [ ] Optimize based on findings
- [ ] Re-run tests to validate improvements

### Phase 6B: Chaos Engineering (Week 6-7) 🔥 NEW
**Tujuan:** Validasi resilience dan fault tolerance

#### 6B.1 Chaos Engineering Principles
1. **Build hypothesis**: Define expected behavior
2. **Introduce controlled failures**: Simulate real-world issues
3. **Observe**: Monitor system behavior
4. **Learn**: Improve based on findings

#### 6B.2 Chaos Scenarios

| Scenario | How to Simulate | Expected Behavior |
|----------|-----------------|-------------------|
| **Tenant DB down** | Kill tenant database connection | Circuit breaker opens, returns 503 |
| **Landlord DB slow** | Add latency to landlord DB | Requests slow but complete |
| **Network partition** | Block network to specific tenant DB | Circuit breaker activates |
| **High latency** | Inject 500ms delay | Timeout handling works |
| **Connection exhaustion** | Reduce pool size, increase load | Graceful degradation |
| **Memory pressure** | Limit container memory | OOM handling, graceful restart |

#### 6B.3 Chaos Testing Tools
- **Chaos Monkey** (Netflix) - Random instance termination
- **Toxiproxy** - Network chaos (latency, disconnect)
- **Pumba** - Docker container chaos
- **LitmusChaos** - Kubernetes-native chaos engineering

#### 6B.4 Chaos Test Example (Toxiproxy)

```bash
# Setup Toxiproxy untuk tenant database
toxiproxy-cli create tenant_db_1 -l localhost:15432 -u localhost:5432

# Add latency chaos
toxiproxy-cli toxic add tenant_db_1 -t latency -a latency=500 -a jitter=100

# Add connection reset chaos
toxiproxy-cli toxic add tenant_db_1 -t reset_peer -a timeout=1000

# Run tests against proxied connection
# Observe: Circuit breaker should open after failures

# Remove chaos
toxiproxy-cli toxic remove tenant_db_1 -n latency_downstream
```

#### 6B.5 Chaos Engineering Checklist

- [ ] Setup chaos testing environment (NEVER in production!)
- [ ] Document expected behavior for each failure scenario
- [ ] Test tenant database failures
- [ ] Test landlord database failures
- [ ] Test network issues (latency, partition)
- [ ] Test resource exhaustion (connections, memory)
- [ ] Verify circuit breaker activation
- [ ] Verify graceful degradation
- [ ] Verify recovery behavior
- [ ] Document findings and improvements

#### 6B.6 Runbook for Common Failures

**Tenant Database Unavailable:**
```
Symptom: 503 errors for specific tenant
Expected: Circuit breaker opens after 5 failures
Action:
  1. Check tenant DB health
  2. Verify circuit breaker state
  3. Wait for auto-recovery (30s timeout)
  4. Manual reset if needed
```

**High Connection Usage:**
```
Symptom: Slow responses, connection timeouts
Expected: Rate limiting kicks in, new connections rejected
Action:
  1. Check connection pool stats
  2. Identify high-usage tenants
  3. Apply rate limiting
  4. Scale up if needed
```

### Phase 7: Deployment (Week 7-8)

**Target Platform: Google Cloud Run** ⚡

1. **Docker setup** dengan:
   - Multi-stage build untuk small image
   - Non-root user
   - **Graceful shutdown** (10s untuk Cloud Run)

2. **Cloud Run configuration:**
   - Min instances: 2 (avoid cold start)
   - Max instances: 100-200 (untuk assessment)
   - Concurrency: 80 requests per instance
   - CPU: 2 vCPU, Memory: 2Gi
   - **CPU throttling disabled** (untuk connection pools)
   - Startup probe + liveness probe

3. **Cloud SQL setup:**
   - Cloud SQL Auth Proxy (automatic via Cloud Run)
   - **max_connections: 1500** (untuk 100K users)
   - Connection via Unix socket
   - **Connection pool KECIL** (5 landlord, 3 tenant per instance)

4. **Monitoring setup (Cloud Monitoring):**
   - Per-tenant metrics
   - Connection pool metrics
   - Circuit breaker status
   - Cloud Run instance count
   - Cloud SQL connections

5. **Alerting setup:**
   - Response time > 500ms (p95)
   - Error rate > 1%
   - Cloud SQL connections > 80%
   - Instance count near max

6. **Pre/Post Assessment automation:**
   - Script untuk scale up sebelum assessment
   - Script untuk scale down setelah assessment (save cost)

7. Documentation

## 14. Success Criteria

### 14.1 Performance
- **Response time**: < 100ms untuk 95th percentile
- **Response time**: < 200ms untuk 99th percentile
- **Throughput**: > 1000 req/s per instance
- **Database queries**: < 50ms untuk 95th percentile
- **Connection pool utilization**: < 80% under normal load

### 14.2 Resilience ⚡ NEW
- **Circuit breaker**: Activates within 5 failures
- **Recovery time**: < 30 seconds after failure resolved
- **Graceful degradation**: No cascade failures
- **Rate limiting**: Effective **per-user** isolation (untuk assessment)
- **Graceful shutdown**: Zero dropped requests during deployment
- **Auto-scaling**: Cloud Run scales 0 → 200 instances dalam < 60 detik

### 14.3 Code Quality
- **Test coverage**: > 80% untuk domain dan application layer
- **Linter**: Zero linter errors
- **Documentation**: All exported functions documented

### 14.4 Maintainability
- **Cyclomatic complexity**: < 10 untuk setiap function
- **Package dependencies**: Minimal dependencies
- **Code duplication**: < 5%

### 14.5 Observability ⚡ NEW
- **Health checks**: All endpoints responding
- **Metrics**: Per-tenant metrics available
- **Alerting**: Critical alerts < 5 minutes response
- **Logging**: Structured logs with tenant context

## 15. Risk Mitigation

### 15.1 Technical Risks
- **Database schema changes**:
  - Initial: Koordinasi dengan tim database untuk existing schema
  - Future: Gunakan migration tooling dengan proper testing dan rollback plan
- **Performance regression**: Benchmark sebelum dan sesudah
- **Breaking changes**: Versioning untuk API
- **Migration failures**: Test migrations thoroughly, backup sebelum production migration
- **Connection pool exhaustion** ⚡ NEW:
  - Mitigation: Very small pools (3/tenant), monitoring, PgBouncer
  - Detection: Connection pool metrics, alerts at 80% usage
  - Recovery: Auto-cleanup idle pools, rate limiting

### 15.2 Resilience Risks ⚡ NEW
- **Tenant database failures**:
  - Mitigation: Circuit breaker pattern
  - Detection: Health checks, circuit breaker metrics
  - Recovery: Auto-recovery after 30s timeout
- **Cascade failures**:
  - Mitigation: Bulkhead pattern (isolated tenant pools)
  - Detection: Per-tenant error rate monitoring
  - Recovery: Rate limiting, circuit breaker
- **Resource exhaustion**:
  - Mitigation: Rate limiting, connection limits
  - Detection: Memory/CPU metrics, pool utilization
  - Recovery: Horizontal scaling, graceful degradation

### 15.3 Process Risks
- **Timeline**: Buffer time untuk unexpected issues
- **Knowledge transfer**: Documentation dan code review
- **Testing**: Comprehensive testing sebelum production
- **Load testing**: Required before production deployment ⚡ NEW
- **Chaos testing**: Validate failure scenarios ⚡ NEW

## 16. Next Steps

1. **Review planning document**: Review dan approve planning
2. **Setup development environment**: Setup local dev environment
3. **Start Phase 1**: Mulai dengan foundation setup
4. **Regular reviews**: Weekly progress review

---

## Appendix: Configuration Quick Reference ⚡ NEW

### Connection Pool Configuration

**For PostgreSQL max_connections = 100 (default):**
```bash
DB_LANDLORD_MAX_CONNS=20
DB_LANDLORD_MIN_CONNS=3
DB_TENANT_MAX_CONNS=3        # Per tenant (small!)
DB_TENANT_MIN_CONNS=1
DB_GLOBAL_MAX_TOTAL_CONNS=80  # Total limit
DB_GLOBAL_MAX_TENANT_POOLS=20 # Max tenants
```

**For PostgreSQL max_connections = 200:**
```bash
DB_LANDLORD_MAX_CONNS=30
DB_LANDLORD_MIN_CONNS=5
DB_TENANT_MAX_CONNS=3
DB_TENANT_MIN_CONNS=1
DB_GLOBAL_MAX_TOTAL_CONNS=180
DB_GLOBAL_MAX_TENANT_POOLS=50
```

### Resilience Configuration

```bash
# Circuit Breaker
CIRCUIT_BREAKER_FAILURE_THRESHOLD=5
CIRCUIT_BREAKER_SUCCESS_THRESHOLD=2
CIRCUIT_BREAKER_TIMEOUT=30s

# Rate Limiting (Normal Mode - per tenant)
RATE_LIMIT_MODE=per_tenant
RATE_LIMIT_REQUESTS_PER_SECOND=100
RATE_LIMIT_BURST_SIZE=200

# Graceful Shutdown
SHUTDOWN_GRACE_PERIOD=30s
SHUTDOWN_DB_TIMEOUT=10s
SHUTDOWN_MAX_TIME=60s
```

### Cache TTL Configuration

| Entity | TTL | Key Pattern |
|--------|-----|-------------|
| Corporate | 5m | `corporate:{id}` |
| User | 2m | `user:{id}` |
| Permissions | 1m | `permission:{user_id}:{tenant_id}` |
| Employee list | 30s | `employee:list:{tenant_id}:{page}:{limit}` |

---

## Appendix B: Massive Assessment Configuration (Cloud Run) ⚡ NEW

### Target Capacity dengan Cloud Run

| Users | Cloud Run Instances | Cloud SQL max_conn | Pool per Instance |
|-------|--------------------|--------------------|-------------------|
| 5,000 | 10-20 | 200 | Landlord: 5, Tenant: 3 |
| 10,000 | 20-40 | 400 | Landlord: 5, Tenant: 3 |
| 50,000 | 80-150 | 1000 | Landlord: 5, Tenant: 3 |
| 100,000 | 150-250 | **1500+** | Landlord: 5, Tenant: 3 |

### Rate Limiting Strategy: Hybrid (RECOMMENDED)

```
┌─────────────────────────────────────────────────────────────────┐
│  HYBRID RATE LIMITING = Per-Tenant + Per-User                  │
│                                                                  │
│  Layer 1 (Per-Tenant): Isolasi antar tenant                    │
│  - Tenant A (assessment): 5000 req/s                           │
│  - Tenant B (normal):      500 req/s                           │
│  → Tenant A tidak mengganggu Tenant B                          │
│                                                                  │
│  Layer 2 (Per-User): Fair distribution dalam tenant            │
│  - Semua users: 20 req/s                                       │
│  → Satu user tidak monopoli quota tenant                       │
└─────────────────────────────────────────────────────────────────┘
```

```bash
# Hybrid Rate Limiting Configuration
RATE_LIMIT_MODE=hybrid

# Layer 1: Per-Tenant (dynamic based on tier/mode)
RATE_LIMIT_TENANT_DEFAULT=500         # Standard tier
RATE_LIMIT_TENANT_ASSESSMENT=5000     # Assessment mode (temporary)

# Layer 2: Per-User
RATE_LIMIT_USER_REQUESTS_PER_SECOND=20
RATE_LIMIT_USER_BURST_SIZE=50
```

**Assessment Mode API:**
```bash
# Enable assessment mode (sebelum assessment)
curl -X POST /api/v1/tenant/assessment-mode \
  -d '{"expected_users": 5000, "duration_hours": 3}'

# Auto-disable setelah duration habis
# Atau manual disable
curl -X DELETE /api/v1/tenant/assessment-mode
```

**Mengapa Hybrid?**
- ✅ Tenant A (5000 users) tidak mengganggu Tenant B (10 users)
- ✅ Individual abuse/bot tetap di-block (per-user limit)
- ✅ Dynamic limit berdasarkan mode (normal vs assessment)

### Cloud Run Configuration

```bash
# Connection via Cloud SQL (Unix socket)
DB_HOST=/cloudsql/project:region:instance
DB_PORT=5432

# Pool size KECIL karena banyak instances!
DB_LANDLORD_MAX_CONNS=5    # 200 instances × 5 = 1000 total
DB_TENANT_MAX_CONNS=3      # Per tenant per instance

# Graceful shutdown - Cloud Run limit 10s
SHUTDOWN_GRACE_PERIOD=10s
SHUTDOWN_MAX_TIME=10s
```

### Pre-Assessment Commands (Cloud Run)

```bash
# Scale UP sebelum assessment
gcloud run services update go-multitenant \
  --min-instances 20 \
  --max-instances 200

gcloud sql instances patch INSTANCE \
  --database-flags max_connections=1500

# Scale DOWN setelah assessment (save cost!)
gcloud run services update go-multitenant \
  --min-instances 2 \
  --max-instances 50

gcloud sql instances patch INSTANCE \
  --database-flags max_connections=200
```

### Pre-Assessment Checklist (Cloud Run)

- [ ] Cloud Run min-instances >= 10
- [ ] Cloud Run max-instances >= 150
- [ ] Cloud SQL max_connections >= 1500
- [ ] Rate limit mode: **per_user**
- [ ] Connection pool: SMALL (5 landlord, 3 tenant)
- [ ] CPU throttling: **disabled**
- [ ] Load test passed (150% expected load)
- [ ] Cloud Monitoring dashboard ready
- [ ] Alerts configured
- [ ] On-call team notified

---

**Document Version**: 2.1
**Last Updated**: 2024
**Author**: Development Team

**Changelog v2.1:**
- Added Massive Assessment Configuration (Appendix B)
- Updated Rate Limiting untuk per-user mode
- Added capacity planning untuk 100,000 users
- Added PgBouncer requirement untuk high load

**Changelog v2.0:**
- Added resilience patterns (Circuit Breaker, Rate Limiting)
- Updated connection pool configuration (smaller pools)
- Added Load Testing phase (6A)
- Added Chaos Engineering phase (6B)
- Added Observability section
- Added Graceful Shutdown specification
- Added Configuration Quick Reference appendix
