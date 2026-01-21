# Arsitektur Aplikasi - Clean Architecture + SOLID + DDD

## 1. Arsitektur Overview

Aplikasi ini menggunakan **Clean Architecture** dengan prinsip **SOLID** dan pola **Domain-Driven Design (DDD)** untuk memastikan:
- Separation of concerns yang jelas
- Testability yang tinggi
- Maintainability yang baik
- Scalability yang optimal

## 2. Layer Architecture

### 2.1 Presentation Layer

**Tanggung Jawab:**
- Handle HTTP requests/responses
- Input validation
- Error response formatting
- Authentication/Authorization middleware

**Teknologi:**
- Chi router (minimal, idiomatic)
- Standard library `net/http`
- Custom middleware

**Struktur:**
```
presentation/http/
├── handlers/          # Request handlers
├── middleware/        # HTTP middleware
├── router.go         # Route definitions
└── server.go         # HTTP server setup
```

**Prinsip:**
- Thin layer: Hanya handle HTTP concerns
- No business logic di handlers
- Delegate ke application layer

### 2.2 Application Layer

**Tanggung Jawab:**
- Use cases (business workflows)
- Command/Query separation (CQRS)
- DTOs (Data Transfer Objects)
- Application services

**Struktur:**
```
application/
├── tenant/
│   ├── dto.go              # Data Transfer Objects
│   ├── create_tenant.go    # Create use case
│   ├── update_tenant.go    # Update use case
│   ├── get_tenant.go       # Get use case
│   └── service.go         # Application service
└── shared/
    ├── command.go          # Command interface
    ├── query.go            # Query interface
    └── handler.go          # Handler interface
```

**Prinsip:**
- Use cases adalah unit of work
- Satu use case = satu business operation
- Stateless: Tidak menyimpan state
- Orchestration: Mengkoordinasikan domain objects

### 2.3 Domain Layer

**Tanggung Jawab:**
- Business logic (core domain)
- Entities (Aggregate Roots)
- Value Objects
- Domain Events
- Repository interfaces
- Domain services

**Struktur:**
```
domain/
├── tenant/
│   ├── entity.go          # Tenant entity (Aggregate Root)
│   ├── value_object.go    # Subdomain, Domain value objects
│   ├── repository.go      # Repository interface
│   ├── service.go         # Domain service interface
│   └── events.go          # Domain events
├── user/
│   └── ...
└── shared/
    ├── aggregate_root.go  # Base aggregate root
    ├── domain_event.go    # Domain event interface
    ├── entity.go          # Base entity
    └── value_object.go    # Base value object
```

**Prinsip:**
- **Rich Domain Model**: Entities punya behavior
- **Ubiquitous Language**: Nama mencerminkan domain
- **Aggregates**: Consistency boundaries
- **Domain Events**: Capture important domain occurrences

### 2.4 Infrastructure Layer

**Tanggung Jawab:**
- Technical implementation
- Repository implementations (sqlc)
- Database connections
- External services
- Caching
- Message queue

**Struktur:**
```
infrastructure/
├── persistence/
│   ├── postgres/
│   │   ├── db.go                    # Database connection
│   │   ├── tenant_repository.go     # Repository implementation
│   │   └── queries/                 # sqlc generated code
│   └── cache/
│       └── redis.go                 # Optional
├── messaging/
│   └── event_bus.go                # Event bus implementation
└── external/
    ├── aws/
    └── mailgun/
```

**Prinsip:**
- Implements interfaces dari domain layer
- Swappable: Bisa swap implementation
- Technical concerns: Tidak ada business logic

## 3. Dependency Flow & Isolation Rules

### 3.1 Dependency Direction (Clean Architecture)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    DEPENDENCY FLOW - INWARD ONLY                             │
│                                                                              │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                      PRESENTATION LAYER                              │   │
│   │                     (HTTP, Middleware)                               │   │
│   │                                                                      │   │
│   │   Can import: application/*, domain/*                               │   │
│   │   CANNOT import: infrastructure/*                                    │   │
│   └────────────────────────────┬────────────────────────────────────────┘   │
│                                │                                             │
│                                ▼                                             │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                      APPLICATION LAYER                               │   │
│   │                    (Use Cases, Services)                             │   │
│   │                                                                      │   │
│   │   Can import: domain/*                                              │   │
│   │   CANNOT import: presentation/*, infrastructure/*                    │   │
│   └────────────────────────────┬────────────────────────────────────────┘   │
│                                │                                             │
│                                ▼                                             │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                        DOMAIN LAYER                                  │   │
│   │              (Entities, Value Objects, Interfaces)                   │   │
│   │                                                                      │   │
│   │   Can import: NOTHING (only standard library)                       │   │
│   │   CANNOT import: presentation/*, application/*, infrastructure/*    │   │
│   │                                                                      │   │
│   │   ⚠️ THIS IS THE CORE - NO EXTERNAL DEPENDENCIES!                   │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                ▲                                             │
│                                │                                             │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                    INFRASTRUCTURE LAYER                              │   │
│   │              (Database, Cache, External Services)                    │   │
│   │                                                                      │   │
│   │   Can import: domain/* (implements interfaces)                      │   │
│   │   CANNOT import: presentation/*, application/*                       │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 3.2 Import Rules (Prevents Circular Dependencies)

```go
// ═══════════════════════════════════════════════════════════════════════════
// GO PACKAGE IMPORT RULES - STRICTLY ENFORCED
// ═══════════════════════════════════════════════════════════════════════════

// ┌─────────────────────────────────────────────────────────────────────────┐
// │ DOMAIN LAYER - internal/domain/*                                        │
// │ IMPORTS: NOTHING from internal/* (only standard library + uuid)        │
// └─────────────────────────────────────────────────────────────────────────┘

// internal/domain/tenant/entity.go
package tenant

import (
    "time"
    "github.com/google/uuid"  // Only external: UUID generation
    // ❌ NEVER: "go-multitenant/internal/infrastructure/..."
    // ❌ NEVER: "go-multitenant/internal/application/..."
    // ❌ NEVER: "go-multitenant/internal/presentation/..."
)

// ┌─────────────────────────────────────────────────────────────────────────┐
// │ APPLICATION LAYER - internal/application/*                              │
// │ IMPORTS: domain/* only                                                  │
// └─────────────────────────────────────────────────────────────────────────┘

// internal/application/tenant/service.go
package tenant

import (
    "context"
    "go-multitenant/internal/domain/tenant"      // ✅ OK: domain
    "go-multitenant/internal/domain/corporate"   // ✅ OK: domain
    // ❌ NEVER: "go-multitenant/internal/infrastructure/..."
    // ❌ NEVER: "go-multitenant/internal/presentation/..."
)

// ┌─────────────────────────────────────────────────────────────────────────┐
// │ INFRASTRUCTURE LAYER - internal/infrastructure/*                        │
// │ IMPORTS: domain/* only (to implement interfaces)                        │
// └─────────────────────────────────────────────────────────────────────────┘

// internal/infrastructure/persistence/postgres/tenant_repository.go
package postgres

import (
    "context"
    "go-multitenant/internal/domain/tenant"      // ✅ OK: implements interface
    "go-multitenant/internal/infrastructure/persistence/postgres/sqlc"  // ✅ OK: same layer
    // ❌ NEVER: "go-multitenant/internal/application/..."
    // ❌ NEVER: "go-multitenant/internal/presentation/..."
)

// ┌─────────────────────────────────────────────────────────────────────────┐
// │ PRESENTATION LAYER - internal/presentation/*                            │
// │ IMPORTS: application/*, domain/*                                        │
// └─────────────────────────────────────────────────────────────────────────┘

// internal/presentation/http/handlers/tenant.go
package handlers

import (
    "net/http"
    "go-multitenant/internal/application/tenant" // ✅ OK: calls use cases
    domaintenant "go-multitenant/internal/domain/tenant" // ✅ OK: uses types
    // ❌ NEVER: "go-multitenant/internal/infrastructure/..."
)
```

### 3.3 Dependency Injection (Wiring at Main)

```go
// ═══════════════════════════════════════════════════════════════════════════
// DEPENDENCY INJECTION - ONLY AT cmd/api/main.go
// ═══════════════════════════════════════════════════════════════════════════
//
// All layers are wired together ONLY in main.go
// This is the ONLY place where infrastructure implementations are connected
// to application services via domain interfaces.

// cmd/api/main.go
package main

import (
    // Infrastructure (implementations)
    "go-multitenant/internal/infrastructure/persistence/postgres"
    "go-multitenant/internal/infrastructure/cache"
    "go-multitenant/internal/infrastructure/resilience"

    // Application (use cases)
    tenantapp "go-multitenant/internal/application/tenant"

    // Presentation (HTTP)
    "go-multitenant/internal/presentation/http/handlers"
    "go-multitenant/internal/presentation/http/middleware"
)

func main() {
    // 1. Create infrastructure implementations
    dbManager := postgres.NewDBManager(cfg.DB)
    tenantRepo := postgres.NewTenantRepository(dbManager)  // implements domain.TenantRepository
    cacheService := cache.NewL1Cache(cfg.Cache)
    rateLimiter := resilience.NewHybridRateLimiter(cfg.RateLimit)
    circuitBreaker := resilience.NewCircuitBreakerManager(cfg.CircuitBreaker)

    // 2. Create application services (inject domain interfaces)
    tenantService := tenantapp.NewTenantService(
        tenantRepo,      // domain.TenantRepository interface
        cacheService,    // domain.CacheService interface
    )

    // 3. Create presentation handlers (inject application services)
    tenantHandler := handlers.NewTenantHandler(tenantService)

    // 4. Create middleware (inject infrastructure)
    rateLimitMiddleware := middleware.RateLimitMiddleware(rateLimiter)
    tenantMiddleware := middleware.TenantMiddleware(dbManager, circuitBreaker)

    // 5. Wire routes
    router := setupRouter(tenantHandler, rateLimitMiddleware, tenantMiddleware)

    // 6. Start server
    server.Start(router)
}
```

### 3.4 Package Structure (Prevents Circular Imports)

```
go-multitenant/
├── cmd/
│   └── api/
│       └── main.go                 # Wiring ONLY here
│
├── internal/                       # Private packages
│   │
│   ├── domain/                     # ⭐ CORE - No dependencies
│   │   ├── tenant/
│   │   │   ├── entity.go          # Tenant aggregate root
│   │   │   ├── repository.go      # Repository INTERFACE
│   │   │   ├── service.go         # Domain service INTERFACE
│   │   │   └── events.go          # Domain events
│   │   ├── user/
│   │   │   └── ...
│   │   ├── corporate/
│   │   │   └── ...
│   │   └── shared/                 # Shared domain types
│   │       ├── errors.go          # Domain errors
│   │       ├── events.go          # Event interfaces
│   │       └── types.go           # Common types (UUID, etc)
│   │
│   ├── application/                # Use cases - depends on domain only
│   │   ├── tenant/
│   │   │   ├── service.go         # TenantService (orchestrates)
│   │   │   ├── create_tenant.go   # CreateTenant use case
│   │   │   ├── get_tenant.go      # GetTenant use case
│   │   │   └── dto.go             # Data Transfer Objects
│   │   └── shared/
│   │       └── interfaces.go      # Common application interfaces
│   │
│   ├── infrastructure/             # Implementations - depends on domain only
│   │   ├── persistence/
│   │   │   ├── postgres/
│   │   │   │   ├── db_manager.go          # Connection management
│   │   │   │   ├── tenant_repository.go   # Implements domain.TenantRepository
│   │   │   │   └── sqlc/                  # Generated code
│   │   │   └── cache/
│   │   │       └── l1_cache.go            # Implements domain.CacheService
│   │   ├── resilience/
│   │   │   ├── circuit_breaker.go
│   │   │   └── rate_limiter.go
│   │   └── config/
│   │       └── config.go
│   │
│   └── presentation/               # HTTP - depends on application & domain
│       └── http/
│           ├── handlers/
│           │   └── tenant_handler.go
│           ├── middleware/
│           │   ├── tenant.go
│           │   ├── rate_limit.go
│           │   └── auth.go
│           └── router.go
│
└── pkg/                            # Public packages (if needed)
    └── errors/
        └── errors.go               # Shared error types
```

### 3.5 Circular Dependency Prevention

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                 HOW TO PREVENT CIRCULAR DEPENDENCIES                         │
│                                                                              │
│   ═══════════════════════════════════════════════════════════════════════   │
│   RULE 1: Domain defines INTERFACES, Infrastructure IMPLEMENTS              │
│   ═══════════════════════════════════════════════════════════════════════   │
│                                                                              │
│   // internal/domain/tenant/repository.go                                   │
│   type TenantRepository interface {    // Interface in DOMAIN               │
│       Save(ctx context.Context, t *Tenant) error                           │
│   }                                                                          │
│                                                                              │
│   // internal/infrastructure/persistence/postgres/tenant_repository.go      │
│   type tenantRepository struct { ... }  // Implementation in INFRA          │
│   func (r *tenantRepository) Save(...) { ... }                             │
│                                                                              │
│   ═══════════════════════════════════════════════════════════════════════   │
│   RULE 2: Never import "up" the layer stack                                 │
│   ═══════════════════════════════════════════════════════════════════════   │
│                                                                              │
│   ❌ WRONG:                                                                  │
│   // internal/domain/tenant/entity.go                                       │
│   import "go-multitenant/internal/infrastructure/persistence"  // CIRCULAR! │
│                                                                              │
│   ✅ CORRECT:                                                               │
│   // Domain never imports infrastructure                                    │
│   // Infrastructure imports domain (to implement interfaces)                │
│                                                                              │
│   ═══════════════════════════════════════════════════════════════════════   │
│   RULE 3: Shared types go in domain/shared or pkg/                         │
│   ═══════════════════════════════════════════════════════════════════════   │
│                                                                              │
│   // If both domain and infrastructure need a type,                         │
│   // put it in domain/shared (they both can import domain)                 │
│                                                                              │
│   // internal/domain/shared/errors.go                                       │
│   var ErrNotFound = errors.New("not found")                                │
│                                                                              │
│   // Both can use it:                                                       │
│   // - internal/domain/tenant/service.go                                   │
│   // - internal/infrastructure/persistence/postgres/tenant_repository.go   │
│                                                                              │
│   ═══════════════════════════════════════════════════════════════════════   │
│   RULE 4: Use Dependency Injection, not direct instantiation               │
│   ═══════════════════════════════════════════════════════════════════════   │
│                                                                              │
│   ❌ WRONG:                                                                  │
│   // internal/application/tenant/service.go                                │
│   func NewTenantService() *TenantService {                                 │
│       repo := postgres.NewTenantRepository()  // Direct dependency!        │
│       return &TenantService{repo: repo}                                    │
│   }                                                                          │
│                                                                              │
│   ✅ CORRECT:                                                               │
│   // internal/application/tenant/service.go                                │
│   func NewTenantService(repo domain.TenantRepository) *TenantService {     │
│       return &TenantService{repo: repo}  // Injected interface!            │
│   }                                                                          │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 3.6 Isolation Between Features

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                      FEATURE ISOLATION (Vertical Slicing)                    │
│                                                                              │
│   Each feature/domain is ISOLATED with its own:                             │
│   - Entity                                                                   │
│   - Repository interface                                                    │
│   - Use cases                                                               │
│   - Handler                                                                  │
│                                                                              │
│   ┌─────────────────┐     ┌─────────────────┐     ┌─────────────────┐      │
│   │     TENANT      │     │      USER       │     │   ASSESSMENT    │      │
│   │                 │     │                 │     │                 │      │
│   │ domain/tenant/  │     │ domain/user/    │     │ domain/assess/  │      │
│   │ app/tenant/     │     │ app/user/       │     │ app/assess/     │      │
│   │ handler/tenant  │     │ handler/user    │     │ handler/assess  │      │
│   │                 │     │                 │     │                 │      │
│   └────────┬────────┘     └────────┬────────┘     └────────┬────────┘      │
│            │                       │                        │               │
│            │    If features need to communicate:            │               │
│            │                       │                        │               │
│            │              ┌────────┴────────┐              │               │
│            └──────────────┤  domain/shared  ├──────────────┘               │
│                           │  (interfaces,   │                               │
│                           │   events,       │                               │
│                           │   common types) │                               │
│                           └─────────────────┘                               │
│                                                                              │
│   ═══════════════════════════════════════════════════════════════════════   │
│   CROSS-FEATURE COMMUNICATION via:                                          │
│   1. Domain Events (async, decoupled)                                       │
│   2. Shared interfaces in domain/shared                                     │
│   3. Application services calling other services (via interface)           │
│   ═══════════════════════════════════════════════════════════════════════   │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 3.7 Tenant Isolation (Multi-tenant)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                         TENANT DATA ISOLATION                                │
│                                                                              │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                        REQUEST FLOW                                  │   │
│   │                                                                      │   │
│   │   Request → TenantMiddleware → AuthMiddleware → Handler → DB       │   │
│   │                   │                                    │            │   │
│   │                   ▼                                    ▼            │   │
│   │           Extract X-Tenant-Id              Query tenant database    │   │
│   │           Lookup corporate                 (NOT landlord!)          │   │
│   │           Get tenant DB name                                        │   │
│   │           Set TenantContext                                         │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                    DATABASE ISOLATION                                │   │
│   │                                                                      │   │
│   │   Landlord DB (shared)          Tenant DBs (isolated)               │   │
│   │   ┌──────────────────┐          ┌──────────────────┐                │   │
│   │   │ users            │          │ tenant_acme      │                │   │
│   │   │ corporates       │          │ ├── employees    │                │   │
│   │   │ (tenant registry)│          │ ├── assessments  │                │   │
│   │   └──────────────────┘          │ └── results      │                │   │
│   │                                 └──────────────────┘                │   │
│   │                                 ┌──────────────────┐                │   │
│   │                                 │ tenant_xyz       │                │   │
│   │                                 │ ├── employees    │                │   │
│   │                                 │ ├── assessments  │                │   │
│   │                                 │ └── results      │                │   │
│   │                                 └──────────────────┘                │   │
│   │                                                                      │   │
│   │   ⚠️ NEVER query tenant_acme data when X-Tenant-Id = xyz!          │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                    CODE ISOLATION                                    │   │
│   │                                                                      │   │
│   │   // internal/presentation/http/middleware/tenant.go                │   │
│   │   func TenantMiddleware(...) {                                      │   │
│   │       tenantID := r.Header.Get("X-Tenant-Id")                       │   │
│   │       corporate := corporateRepo.FindByID(tenantID)                 │   │
│   │       tenantPool := dbManager.GetTenantPool(corporate.Database)     │   │
│   │                                                                      │   │
│   │       // Store in context - ALL subsequent code uses this           │   │
│   │       ctx = context.WithValue(ctx, TenantContextKey, tenantCtx)     │   │
│   │   }                                                                  │   │
│   │                                                                      │   │
│   │   // internal/infrastructure/persistence/postgres/employee_repo.go  │   │
│   │   func (r *employeeRepository) FindAll(ctx context.Context) {       │   │
│   │       // Get tenant-specific pool from context                      │   │
│   │       pool := GetTenantPoolFromContext(ctx)  // ✅ Isolated!        │   │
│   │       return r.queries.WithTx(pool).ListEmployees(ctx)              │   │
│   │   }                                                                  │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

## 4. SOLID Principles Implementation

### 4.1 Single Responsibility Principle (SRP)

**Contoh:**
```go
// ✅ Good: Satu tanggung jawab
type TenantRepository interface {
    Save(ctx context.Context, tenant *Tenant) error
    FindByID(ctx context.Context, id uint) (*Tenant, error)
}

// ❌ Bad: Multiple responsibilities
type TenantService struct {
    // Handles persistence, validation, notification, etc.
}
```

### 4.2 Open/Closed Principle (OCP)

**Contoh:**
```go
// ✅ Good: Open for extension via interface
type EventBus interface {
    Publish(ctx context.Context, event DomainEvent) error
}

// Bisa extend dengan implementasi baru tanpa ubah existing code
type RabbitMQEventBus struct { ... }
type InMemoryEventBus struct { ... }
```

### 4.3 Liskov Substitution Principle (LSP)

**Contoh:**
```go
// ✅ Good: Implementasi bisa di-substitute
type TenantRepository interface {
    FindByID(ctx context.Context, id uint) (*Tenant, error)
}

// Semua implementasi bisa di-substitute
type PostgresTenantRepository struct { ... }
type MockTenantRepository struct { ... }
```

### 4.4 Interface Segregation Principle (ISP)

**Contoh:**
```go
// ✅ Good: Small, focused interfaces
type Reader interface {
    Read(ctx context.Context, id uint) (*Entity, error)
}

type Writer interface {
    Write(ctx context.Context, entity *Entity) error
}

// ❌ Bad: Large interface dengan methods tidak digunakan
type Repository interface {
    Read(...)
    Write(...)
    Delete(...)
    Update(...)
    // Client hanya butuh Read, tapi dipaksa implement semua
}
```

### 4.5 Dependency Inversion Principle (DIP)

**Contoh:**
```go
// ✅ Good: Domain define interface, Infrastructure implement
// Domain layer
type TenantRepository interface {
    Save(ctx context.Context, tenant *Tenant) error
}

// Infrastructure layer
type postgresTenantRepository struct {
    q *queries.Queries
}

func (r *postgresTenantRepository) Save(ctx context.Context, tenant *Tenant) error {
    // Implementation
}
```

## 5. DDD Patterns Implementation

### 5.1 Entities

**Karakteristik:**
- Punya identity yang unik
- Identity tetap meski atribut berubah
- Bisa di-track sepanjang lifecycle

**Contoh:**
```go
type Tenant struct {
    AggregateRoot
    ID        uint      // Identity
    UUID      string    // Business identity
    Name      string    // Bisa berubah
    Subdomain Subdomain // Value object
}
```

### 5.2 Value Objects

**Karakteristik:**
- Tidak punya identity
- Immutable
- Equality berdasarkan value
- Self-validating

**Contoh:**
```go
type Subdomain struct {
    value string // Private, immutable
}

func NewSubdomain(value string) (*Subdomain, error) {
    // Validation
    if !isValidSubdomain(value) {
        return nil, errors.New("invalid subdomain")
    }
    return &Subdomain{value: strings.ToLower(value)}, nil
}

func (s Subdomain) Value() string {
    return s.value // Read-only access
}
```

### 5.3 Aggregates

**Karakteristik:**
- Cluster of entities dan value objects
- Consistency boundary
- Aggregate Root sebagai entry point
- Transaction boundary

**Contoh:**
```go
// Tenant adalah Aggregate Root
type Tenant struct {
    AggregateRoot
    Settings TenantSettings // Child entity
    // Semua perubahan harus melalui Tenant
}

func (t *Tenant) UpdateSettings(settings TenantSettings) error {
    // Business rules
    t.Settings = settings
    t.AddDomainEvent(NewSettingsUpdatedEvent(t.UUID))
    return nil
}
```

### 5.4 Domain Events

**Karakteristik:**
- Mencatat sesuatu yang penting terjadi
- Immutable
- Punya timestamp
- Bisa trigger side effects

**Contoh:**
```go
type TenantCreatedEvent struct {
    TenantUUID string
    TenantName string
    OccurredAt time.Time
}

func (e *TenantCreatedEvent) EventName() string {
    return "tenant.created"
}
```

### 5.5 Repositories

**Karakteristik:**
- Abstraksi untuk persistence
- Interface di domain layer
- Implementasi di infrastructure layer
- Per aggregate root

**Contoh:**
```go
// Domain layer
type TenantRepository interface {
    Save(ctx context.Context, tenant *Tenant) error
    FindByID(ctx context.Context, id uint) (*Tenant, error)
}

// Infrastructure layer
type postgresTenantRepository struct {
    q *queries.Queries
}
```

### 5.6 Domain Services

**Karakteristik:**
- Business logic yang tidak cocok di entity
- Stateless
- Operasi yang melibatkan multiple entities

**Contoh:**
```go
type TenantDomainService interface {
    ValidateSubdomainUniqueness(ctx context.Context, subdomain string) error
    CanDeactivate(ctx context.Context, tenantID uint) error
}
```

## 6. Data Flow

### 6.1 Request Flow

```
HTTP Request
    ↓
Router (Chi)
    ↓
Middleware (Auth, Tenant, Logger)
    ↓
Handler (Presentation Layer)
    ↓
Application Service (Application Layer)
    ↓
Use Case Handler
    ↓
Domain Entity (Domain Layer)
    ↓
Repository Interface (Domain Layer)
    ↓
Repository Implementation (Infrastructure Layer)
    ↓
Database (PostgreSQL via sqlc)
```

### 6.2 Response Flow

```
Database Result
    ↓
Repository Implementation
    ↓
Map to Domain Entity
    ↓
Domain Entity
    ↓
Use Case Handler
    ↓
Map to DTO
    ↓
Application Service
    ↓
Handler
    ↓
HTTP Response
```

## 7. Error Handling Strategy

### 7.1 Error Types

```go
// Domain errors
var ErrTenantNotFound = errors.New("tenant not found")

// Application errors
type ValidationError struct {
    Field   string
    Message string
}

// Infrastructure errors
type DatabaseError struct {
    Err error
}
```

### 7.2 Error Flow

```
Domain Layer
    ↓ (returns domain errors)
Application Layer
    ↓ (wraps with context)
Presentation Layer
    ↓ (formats for HTTP)
HTTP Response
```

## 8. Testing Strategy

### 8.1 Unit Tests

- **Location**: `*_test.go` di setiap package
- **Scope**: Single unit (function, method)
- **Mocking**: Interface-based
- **Speed**: Fast (< 1ms per test)

### 8.2 Integration Tests

- **Location**: `tests/integration/`
- **Scope**: Multiple units working together
- **Database**: Real database (test container)
- **Speed**: Medium (< 100ms per test)

### 8.3 BDD Tests

- **Location**: `features/`
- **Scope**: End-to-end scenarios
- **Format**: Gherkin
- **Speed**: Slow (< 1s per scenario)

## 9. Performance Considerations

### 9.1 Database

- **Connection pooling**: pgxpool dengan proper config
- **Prepared statements**: Otomatis oleh sqlc
- **Query optimization**: Indexes, query analysis
- **Batch operations**: Untuk bulk operations

### 9.2 Caching

- **L1 Cache**: In-memory (sync.Map atau custom)
- **L2 Cache**: Redis (optional)
- **Cache keys**: Consistent naming
- **TTL**: Appropriate expiration

### 9.3 HTTP

- **Connection limits**: Max connections
- **Timeouts**: Read, write, idle
- **Keep-alive**: Enable
- **Compression**: gzip

## 10. Security Considerations

### 10.1 Authentication

- **JWT**: Token-based
- **Password**: bcrypt/argon2
- **Token expiration**: Short-lived

### 10.2 Authorization

- **RBAC**: Role-based
- **Tenant isolation**: Strict isolation
- **Permission checks**: Di setiap endpoint

### 10.3 Input Validation

- **Validation**: All inputs
- **Sanitization**: User input
- **SQL injection**: Prevention via sqlc

## 11. Scalability Considerations

### 11.1 Horizontal Scaling

- **Stateless**: Application stateless
- **Load balancing**: Multiple instances
- **Session**: External session store

### 11.2 Vertical Scaling

- **Goroutines**: Efficient concurrency
- **Memory**: Efficient memory usage
- **CPU**: Efficient CPU usage

### 11.3 Database Scaling

- **Read replicas**: Untuk read-heavy
- **Connection pooling**: Proper pool size
- **Query optimization**: Indexes, queries

## 12. Resilience Patterns ⚡ NEW

### 12.1 Circuit Breaker

**Purpose:** Mencegah cascade failure ketika tenant database atau external service tidak available.

```
        ┌─────────────────────────────────────────────────┐
        │              Circuit Breaker States              │
        │                                                  │
        │   ┌──────────┐    5 failures    ┌──────────┐   │
        │   │  CLOSED  │ ───────────────► │   OPEN   │   │
        │   │ (normal) │                  │ (reject) │   │
        │   └──────────┘                  └──────────┘   │
        │        ▲                             │          │
        │        │                             │ 30s      │
        │        │ 2 successes                 ▼          │
        │        │                      ┌───────────┐    │
        │        └───────────────────── │ HALF-OPEN │    │
        │                               │  (test)   │    │
        │                               └───────────┘    │
        │                                     │          │
        │                             1 failure│          │
        │                                     ▼          │
        │                               Back to OPEN     │
        └─────────────────────────────────────────────────┘
```

**Configuration:**
- Failure threshold: 5 consecutive failures
- Success threshold: 2 consecutive successes (half-open → closed)
- Timeout: 30 seconds (open → half-open)

**Usage:**
- Per-tenant database connections
- External service calls

### 12.2 Rate Limiting

**Purpose:** Mencegah satu tenant menghabiskan resources.

**Algorithm:** Token Bucket
- Each tenant has own bucket
- Bucket capacity: 200 tokens (burst)
- Refill rate: 100 tokens/second

```
                    ┌─────────────────────┐
                    │    Token Bucket     │
                    │                     │
        Request ──► │ ┌─┐ ┌─┐ ┌─┐ ┌─┐   │ ──► Process
                    │ │●│ │●│ │●│ │ │   │
                    │ └─┘ └─┘ └─┘ └─┘   │
                    │   Tokens: 3/200    │
                    │                     │
                    │  Refill: 100/sec   │
                    └─────────────────────┘
                              │
                              │ If no tokens
                              ▼
                         429 Too Many
                          Requests
```

### 12.3 Graceful Shutdown

**Shutdown Sequence:**
```
1. Receive SIGTERM/SIGINT
         │
         ▼
2. Stop accepting new requests
         │
         ▼
3. Wait for in-flight requests (max 30s)
         │
         ▼
4. Close HTTP server
         │
         ▼
5. Close database connections (max 10s)
         │
         ▼
6. Exit
```

**Timeouts:**
- Grace period: 30 seconds
- DB shutdown: 10 seconds
- Max total: 60 seconds

## 13. Observability ⚡ NEW

### 13.1 Health Check Architecture

```
                    ┌─────────────────────────────────────┐
                    │           Health Endpoints           │
                    │                                      │
                    │  ┌──────────────────────────────┐   │
                    │  │ GET /health                  │   │
                    │  │ - Basic liveness             │   │
                    │  │ - Response: {"status":"ok"}  │   │
                    │  └──────────────────────────────┘   │
                    │                                      │
                    │  ┌──────────────────────────────┐   │
                    │  │ GET /health/ready            │   │
                    │  │ - Readiness check            │   │
                    │  │ - Checks: landlord DB        │   │
                    │  │ - Used by: K8s readiness     │   │
                    │  └──────────────────────────────┘   │
                    │                                      │
                    │  ┌──────────────────────────────┐   │
                    │  │ GET /health/detailed         │   │
                    │  │ - Comprehensive (internal)   │   │
                    │  │ - Checks all components      │   │
                    │  │ - Auth required              │   │
                    │  └──────────────────────────────┘   │
                    └─────────────────────────────────────┘
```

**Health Check Components:**

| Component | Check | Criticality |
|-----------|-------|-------------|
| Landlord DB | Ping | Critical |
| Tenant Pools | Count, utilization | Important |
| Circuit Breakers | State (open/closed) | Important |
| Memory | Usage | Warning |

### 13.2 Per-Tenant Metrics Architecture

```
        ┌─────────────────────────────────────────────────────┐
        │                 Metrics Collection                   │
        │                                                      │
        │   Request ──► Middleware ──► Handler ──► Response   │
        │                   │                          │       │
        │                   ▼                          ▼       │
        │           ┌──────────────────────────────────┐      │
        │           │      Metrics Collector           │      │
        │           │                                  │      │
        │           │  Per Tenant:                     │      │
        │           │  - request_count                 │      │
        │           │  - error_count                   │      │
        │           │  - latency_p50, p95, p99        │      │
        │           │                                  │      │
        │           │  Per System:                     │      │
        │           │  - connection_pool_size          │      │
        │           │  - circuit_breaker_state         │      │
        │           │  - rate_limit_exceeded           │      │
        │           └──────────────────────────────────┘      │
        │                          │                           │
        │                          ▼                           │
        │           ┌──────────────────────────────────┐      │
        │           │    GET /metrics/tenants          │      │
        │           │    GET /metrics/tenants/{id}     │      │
        │           │    GET /metrics/system           │      │
        │           └──────────────────────────────────┘      │
        └─────────────────────────────────────────────────────┘
```

### 13.3 Logging Architecture

**Structured Log Format:**
```json
{
    "timestamp": "2024-01-15T10:30:00Z",
    "level": "info",
    "msg": "request completed",
    "request_id": "abc-123",
    "tenant_id": "550e8400-e29b-41d4-a716-446655440000",
    "tenant_name": "Acme Corp",
    "user_id": "user-456",
    "method": "GET",
    "path": "/api/v1/employees",
    "status": 200,
    "latency_ms": 45,
    "db_queries": 2
}
```

**Log Context Flow:**
```
Request ──► Logger Middleware ──► Tenant Middleware ──► Auth Middleware ──► Handler
                │                        │                     │              │
                ▼                        ▼                     ▼              ▼
          + request_id            + tenant_id            + user_id       + response
                                  + tenant_name
```

### 13.4 Alerting Rules

| Alert | Condition | Severity | Action |
|-------|-----------|----------|--------|
| High Latency | p95 > 150ms for 5m | Warning | Investigate |
| High Error Rate | > 1% for 5m | Critical | On-call |
| Circuit Open | Any circuit open | Warning | Check tenant DB |
| Pool Exhaustion | > 80% utilization | Warning | Scale/investigate |
| Rate Limited | > 10 req/s rejected | Info | Review limits |

## 14. Data Flow Diagrams ⚡ UPDATED

### 14.1 Request Flow with Resilience

```
HTTP Request
    │
    ▼
┌─────────────────────────────────────────────────────────────┐
│                    Middleware Chain                          │
│                                                              │
│  ┌──────────┐   ┌──────────┐   ┌──────────┐   ┌──────────┐ │
│  │ Request  │──►│  Rate    │──►│ Metrics  │──►│  Tenant  │ │
│  │   ID     │   │ Limiter  │   │          │   │          │ │
│  └──────────┘   └──────────┘   └──────────┘   └──────────┘ │
│                      │                              │        │
│                      ▼                              ▼        │
│               429 if exceeded              Circuit Breaker   │
│                                                  check       │
│                                                    │         │
│                                                    ▼         │
│  ┌──────────┐   ┌──────────┐                503 if open     │
│  │  Auth    │──►│ Handler  │                               │
│  └──────────┘   └──────────┘                               │
└─────────────────────────────────────────────────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │ Application     │
              │ Service         │
              └─────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │ Repository      │──► Tenant DB (via Circuit Breaker)
              │ (uses cached    │
              │  corporate)     │
              └─────────────────┘
                        │
                        ▼
              ┌─────────────────┐
              │ Response        │
              │ + Metrics       │
              └─────────────────┘
```

---

**Document Version**: 2.0
**Last Updated**: 2024

**Changelog v2.0:**
- Added Resilience Patterns section (Circuit Breaker, Rate Limiting, Graceful Shutdown)
- Added Observability section (Health Checks, Per-Tenant Metrics, Logging, Alerting)
- Updated Data Flow with resilience patterns
