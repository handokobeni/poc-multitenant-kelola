# Technical Specification

## 1. Technology Stack

### 1.1 Core Technologies

| Component | Technology | Version | Reason |
|-----------|-----------|---------|--------|
| Language | Go | 1.25+ | Latest stable, performance, concurrency |
| HTTP Router | chi | v5.x | Minimal, idiomatic, fast |
| Database Driver | pgx/v5 | v5.x | Native PostgreSQL driver (high performance, tidak pakai database/sql wrapper) |
| SQL Codegen | sqlc | v1.x | Type-safe SQL, no ORM overhead |
| Testing | testing + testify | - | Standard library + assertions |
| BDD Testing | Ginkgo + Gomega | v2.x | BDD framework |
| Linting | golangci-lint | latest | Comprehensive linting |

### 1.2 Optional Dependencies

| Component | Technology | When to Use |
|-----------|-----------|-------------|
| Logging | zerolog | If standard log insufficient |
| Cache | redis | If caching needed |
| Queue | rabbitmq | If async processing needed |
| Config | godotenv | For local development (loads .env file) |
| Secret Manager | GCP Secret Manager / Vault | For production secret management (optional) |
| Migration | golang-migrate/migrate | For future database schema changes |

### 1.3 Development Tools

- **go**: Official Go toolchain
- **sqlc**: SQL code generation
- **golangci-lint**: Linter
- **make**: Build automation
- **docker**: Containerization
- **git**: Version control

## 2. Project Configuration

### 2.1 go.mod

```go
module go-multitenant

go 1.21

require (
    // HTTP Router
    github.com/go-chi/chi/v5 v5.0.10
    
    // Database
    github.com/jackc/pgx/v5 v5.5.0
    
    // Testing
    github.com/stretchr/testify v1.8.4
    github.com/onsi/ginkgo/v2 v2.13.0
    github.com/onsi/gomega v1.29.0
    
    // Optional
    github.com/rs/zerolog v1.31.0
    github.com/joho/godotenv v1.5.1
    
    // Secret Management (optional, untuk production)
    cloud.google.com/go/secretmanager v1.11.1  // Google Secret Manager
    github.com/hashicorp/vault/api v1.10.0     // HashiCorp Vault
    
    // Migration (untuk future schema changes)
    github.com/golang-migrate/migrate/v4 v4.17.0  // Database migration tooling
)
```

### 2.2 sqlc.yaml

**Konfigurasi sqlc untuk Multi-Database:**

Karena sqlc mendukung multiple SQL configurations, kita bisa define queries untuk landlord dan tenant databases:

```yaml
# sqlc.yaml
version: "2"
sql:
  # Landlord database queries (users, corporates)
  - engine: "postgresql"
    queries: "sqlc/queries/landlord"
    schema: ["sqlc/schema/landlord"]
    gen:
      go:
        package: "queries"
        out: "internal/infrastructure/persistence/postgres/queries/landlord"
        sql_package: "pgx/v5"
        emit_interface: true
        emit_json_tags: true
        emit_prepared_queries: true
        emit_exact_table_names: false
        emit_empty_slices: true
  
  # Tenant database queries (employee, dll)
  - engine: "postgresql"
    queries: "sqlc/queries/tenant"
    schema: ["sqlc/schema/tenant"]
    gen:
      go:
        package: "queries"
        out: "internal/infrastructure/persistence/postgres/queries/tenant"
        sql_package: "pgx/v5"
        emit_interface: true
        emit_json_tags: true
        emit_prepared_queries: true
        emit_exact_table_names: false
        emit_empty_slices: true
```

**Alternative (Jika semua di satu package):**

Jika prefer semua queries di satu package:

```yaml
# sqlc.yaml
version: "2"
sql:
  - engine: "postgresql"
    queries: "sqlc/queries"
    schema: ["sqlc/schema/landlord", "sqlc/schema/tenant"]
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

**Struktur File sqlc:**

```
sqlc/
├── schema/
│   ├── landlord/
│   │   ├── corporates.sql    # Schema reference (existing table)
│   │   └── users.sql         # Schema reference (existing table)
│   └── tenant/
│       └── employee.sql      # Schema reference (existing table)
└── queries/
    ├── landlord/
    │   ├── corporate.sql     # Queries untuk corporates
    │   └── user.sql          # Queries untuk users
    └── tenant/
        └── employee.sql      # Queries untuk employees
```

**Important Notes**: 
- ✅ **Initial database sudah ada**: Project ini menggunakan existing database untuk initial setup
- ✅ **Future changes dengan migrations**: Perubahan schema ke depannya akan menggunakan migration files
- ✅ **Schema files untuk reference**: File di `sqlc/schema/` digunakan oleh sqlc untuk type checking dan code generation
- ✅ **Semua queries menggunakan sqlc**: Semua database queries HARUS menggunakan sqlc untuk type safety
- ✅ **Repository menggunakan generated code**: Repository implementation menggunakan generated `queries.Queries`, bukan raw `pool.Query()`
- ⚠️ **Pastikan schema match**: Schema files di `sqlc/schema/` harus selalu sync dengan database schema (setelah migration)

### 2.3 .golangci.yml

```yaml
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
    - exportloopref
    - goconst
    - gocyclo
    - goerr113
    - gomnd
    - goprintffuncname
    - gosec
    - nakedret
    - noctx
    - nolintlint
    - rowserrcheck
    - scopelint
    - unconvert
    - unparam
    - whitespace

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
  gocyclo:
    min-complexity: 15
  govet:
    check-shadowing: true
  revive:
    rules:
      - name: exported
        severity: warning
        disabled: false
      - name: var-naming
        severity: warning
        disabled: false

issues:
  exclude-use-default: false
  max-issues-per-linter: 0
  max-same-issues: 0
  exclude-rules:
    - path: _test.go
      linters:
        - errcheck
        - gosec
```

## 3. Database Strategy

### 3.0 Database Schema Management

**Initial Setup:** Project ini menggunakan **existing database** yang sudah ada untuk initial setup.

**Future Schema Changes:** Untuk perubahan database schema ke depannya, akan menggunakan **migration tooling** di Go.

**Migration Tool:** `golang-migrate/migrate` (recommended) atau alternatif lain

**Database Schema Approach:**

**Initial Setup (Existing Database):**
- ✅ **Existing database**: Database (landlord + tenant databases) sudah ada dan running
- ✅ **Schema reference files**: File di `sqlc/schema/` digunakan oleh sqlc untuk type checking dan code generation
- ✅ **Initial state**: Tidak ada migration files untuk initial setup

**Future Schema Changes (Migrations):**
- ✅ **Migration tooling**: `golang-migrate/migrate` untuk manage schema changes
- ✅ **Versioned migrations**: Setiap perubahan schema dalam migration files yang versioned
- ✅ **Up/Down migrations**: Support untuk rollback jika diperlukan

**Initial Setup Workflow:**
1. Database schema sudah ada di PostgreSQL
2. Buat schema reference files di `sqlc/schema/` untuk dokumentasi dan sqlc code generation
3. Buat query files di `sqlc/queries/`
4. Generate sqlc code: `make sqlc-generate`
5. Implement repository menggunakan generated code

**Future Schema Changes Workflow:**
1. Buat migration file baru: `migrate create -ext sql -dir migrations/landlord add_column_to_users`
2. Tulis SQL up dan down migration
3. Run migration: `migrate -path migrations/landlord -database "postgres://..." up`
4. Update schema reference files di `sqlc/schema/` untuk match dengan new schema
5. Regenerate sqlc code: `make sqlc-generate`
6. Update repository implementation jika diperlukan

### 3.1 Multi-Tenant Database Architecture

**Arsitektur Database:**
- **Landlord Database**: Database utama yang menyimpan data global (users, corporates)
- **Tenant Databases**: Setiap tenant memiliki database terpisah dengan nama unik
- **Database Mapping**: Tabel `corporates` di landlord database menyimpan mapping tenant ID → database name

**Struktur Database:**

```
┌─────────────────────────────────────┐
│     Landlord Database               │
│  ┌──────────────────────────────┐  │
│  │ users                        │  │  (id, name, email, phone, password, 
│  │ - id (uuid)                  │  │   photo, address, status, created_at,
│  │ - name                       │  │   updated_at, sub)
│  │ - email                      │  │
│  │ - password                   │  │
│  │ - ...                        │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ corporates                   │  │  (id, name, domain, database, 
│  │ - id (uuid) ← X-Tenant-Id    │  │   logo, address, status, ...)
│  │ - name                       │  │
│  │ - domain                     │  │
│  │ - database ← tenant db name  │  │
│  │ - status                     │  │
│  │ - ...                        │  │
│  └──────────────────────────────┘  │
└─────────────────────────────────────┘
           │
           │ Switch connection based on X-Tenant-Id
           │
           ▼
┌─────────────────────────────────────┐
│    Tenant Database (tenant_db_1)    │
│  ┌──────────────────────────────┐  │
│  │ employee                     │  │  (Tenant-specific data)
│  │ - id                         │  │
│  │ - user_id (FK to landlord)   │  │
│  │ - tenant_id                  │  │
│  │ - ...                        │  │
│  └──────────────────────────────┘  │
│  ┌──────────────────────────────┐  │
│  │ ... (other tenant tables)    │  │
│  └──────────────────────────────┘  │
└─────────────────────────────────────┘
```

### 3.2 Connection Configuration

### 3.2 Connection Pool Configuration

**⚠️ Important: Single PostgreSQL Instance dengan Multi-Database**

**Arsitektur Penting:**
```
┌─────────────────────────────────────────────────────────┐
│          PostgreSQL Instance (satu server)              │
│         max_connections = 100 (GLOBAL LIMIT)            │
│                                                          │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐ │
│  │  Database    │  │  Database    │  │  Database    │ │
│  │  "landlord"  │  │ "tenant_1"   │  │ "tenant_2"   │ │
│  │              │  │              │  │              │ │
│  │  - users     │  │  - employee  │  │  - employee  │ │
│  │  - corporates│  │  - ...       │  │  - ...       │ │
│  └──────────────┘  └──────────────┘  └──────────────┘ │
│                                                          │
│  ┌──────────────┐  ┌──────────────┐  ... (lebih banyak)│
│  │ "tenant_3"   │  │ "tenant_4"   │                    │
│  └──────────────┘  └──────────────┘                    │
└─────────────────────────────────────────────────────────┘
           ↑                    ↑
           │                    │
    [Connection Pool]    [Connection Pool]
    Landlord DB          Tenant DB 1
    (20 connections)     (3 connections)
           │                    │
           └────────────────────┴───────────────┐
                                                │
                    TOTAL: Semua pools sharing │
                    PostgreSQL instance dengan │
                    limit max_connections = 100 │
```

**⚠️ Key Point:**
- Setiap tenant **memiliki database berbeda** (tenant_1, tenant_2, tenant_3, dll)
- Tapi **SEMUA database berada di SATU PostgreSQL instance yang sama**
- PostgreSQL **instance** (bukan per database) punya **global limit** `max_connections`
- Limit ini **dibagi untuk SEMUA database** di instance tersebut

**Problem Analysis:**

⚠️ **PostgreSQL default `max_connections = 100`** adalah **GLOBAL LIMIT untuk seluruh instance**, bukan per database!

Jika setiap database (landlord + setiap tenant) memiliki pool sendiri dengan MaxConns: 10:
- 1 Landlord DB: **10 connections**
- 10 Tenant DBs: **100 connections** (10 × 10) ❌
- **Total: 110 connections** ❌ (sudah melebihi limit 100!)

Atau dengan pool lebih besar (MaxConns: 100):
- 1 Landlord DB: **100 connections** ❌ (sudah melebihi limit!)
- 10 Tenant DBs: **1,000 connections** (10 × 100) ❌
- **Total: 1,100 connections** ❌ (mustahil!)

**Error yang akan terjadi:**
```
FATAL: remaining connection slots are reserved for non-replication superuser connections
```

**Mengapa Pool Tenant Harus Kecil?**

**Bukan karena database sama**, tapi karena:
1. ✅ Setiap tenant punya **database berbeda** (benar!)
2. ⚠️ Tapi **semua database sharing satu PostgreSQL instance**
3. ⚠️ PostgreSQL instance punya **global limit** `max_connections`
4. ⚠️ Semua connection pools (landlord + semua tenant) **harus share limit ini**

**Jadi:**
- Pool kecil per tenant = bisa support **lebih banyak tenants** dalam satu instance
- Pool besar per tenant = cepat habis connection slots, hanya bisa support **sedikit tenants**

**Perbandingan Arsitektur:**

**Arsitektur Saat Ini (Single Instance - Multi Database):**
```
PostgreSQL Instance (max_connections = 100)
├── landlord database
├── tenant_1 database
├── tenant_2 database
└── ... (20-50 tenant databases)
```
**Limit:** Global limit 100 connections untuk SEMUA database  
**Pool Strategy:** Pool kecil (3/tenant) untuk bisa support banyak tenants

**Alternatif Arsitektur (Multiple Instances - One per Tenant):**
```
PostgreSQL Instance 1 (max_connections = 100)
└── tenant_1 database
    → Bisa pakai pool besar (misal 50 connections)

PostgreSQL Instance 2 (max_connections = 100)
└── tenant_2 database
    → Bisa pakai pool besar (misal 50 connections)

... (setiap tenant punya instance sendiri)
```
**Limit:** Per instance (100 connections per tenant)  
**Pool Strategy:** Bisa pool besar karena tidak sharing dengan tenant lain  
**Trade-off:** Lebih mahal, lebih kompleks, lebih sulit maintenance

**Kesimpulan:**
- ✅ **Database berbeda** (benar!) - setiap tenant punya database sendiri
- ⚠️ **Instance sama** - semua database di satu PostgreSQL instance
- ⚠️ **Limit global** - max_connections berlaku untuk seluruh instance, bukan per database
- 💡 **Solusi:** Pool kecil per tenant untuk efisiensi, atau gunakan PgBouncer untuk connection multiplexing

**Solusi:**
1. ✅ Gunakan pool **sangat kecil** per tenant
2. ✅ **Increase** PostgreSQL `max_connections` untuk production
3. ✅ Gunakan **PgBouncer** untuk connection pooling yang efisien

**Recommended Configuration untuk Single Instance:**

**Opsi 1: Pool Kecil dengan Default max_connections = 100** (untuk Development/Small Production)

```go
// Database connection pool settings (sangat konservatif)
type DBConfig struct {
    // Landlord database pool
    LandlordMaxConns: 20      // Landlord queries
    LandlordMinConns: 3
    
    // Tenant database pools (SANGAT kecil per tenant)
    TenantMaxConns: 3         // Per tenant database (small!)
    TenantMinConns: 1         // Per tenant database
    
    // Global limits (HARUS < max_connections, biarkan buffer)
    GlobalMaxTotalConns: 80   // Total limit (buffer 20 untuk admin/backup)
    GlobalMaxTenantPools: 20  // Max tenant pools (20 × 3 + 20 = 80)
    
    // Connection lifecycle
    MaxConnLifetime: 30m
    MaxConnIdleTime: 5m
    HealthCheckPeriod: 1m
}
```

**Perhitungan dengan max_connections = 100:**
- Landlord: **20 connections**
- 20 Active tenants: **60 connections** (20 × 3)
- **Total: ~80 connections** ✅ (dalam batas 100, buffer 20)

**⚠️ Batasan:** Hanya bisa handle ~20 active tenants secara bersamaan dengan default config.

**Opsi 2: Increase max_connections untuk Production** (Recommended)

Untuk production, **WAJIB increase** PostgreSQL `max_connections`:

```sql
-- postgresql.conf
max_connections = 200  # Atau lebih tinggi tergantung resources
```

Dengan `max_connections = 200`:
```go
type DBConfig struct {
    LandlordMaxConns: 30
    LandlordMinConns: 5
    
    TenantMaxConns: 3         // Tetap kecil untuk efisiensi
    TenantMinConns: 1
    
    GlobalMaxTotalConns: 180  // Buffer 20
    GlobalMaxTenantPools: 50  // 50 × 3 + 30 = 180
}
```

**Perhitungan dengan max_connections = 200:**
- Landlord: **30 connections**
- 50 Active tenants: **150 connections** (50 × 3)
- **Total: ~180 connections** ✅ (dalam batas 200)

**Trade-off Pool Kecil vs Pool Besar:**

| Strategi | Pool Size | Max Tenants (100 conns) | Max Tenants (200 conns) | Kekurangan |
|----------|-----------|-------------------------|-------------------------|------------|
| **Pool Kecil** | 3/tenant | ~26 tenants | ~56 tenants | Potensi bottleneck jika banyak concurrent requests per tenant |
| **Pool Sedang** | 5/tenant | ~16 tenants | ~34 tenants | Lebih baik untuk load, tapi lebih sedikit tenants |
| **Pool Besar** | 10/tenant | ~8 tenants | ~17 tenants | Best performance per tenant, tapi sangat sedikit tenants |

**Kenapa Pool 3 per Tenant?**

1. **Efisiensi Resource**: Dengan pool kecil, bisa support lebih banyak tenants dalam satu instance
2. **Connection Reuse**: pgxpool sudah efficiently reuse connections dalam pool
3. **Burst Handling**: Pool 3 masih cukup untuk handle burst traffic per tenant (karena connection reuse)
4. **Scalability**: Bisa handle 20-50 tenants dengan default/small max_connections

**Kapan Perlu Pool Lebih Besar?**

Jika tenant tertentu punya **load sangat tinggi**:
- Option 1: Increase pool untuk tenant tertentu (programmatic)
- Option 2: Move tenant tersebut ke **separate PostgreSQL instance** (better isolation)
- Option 3: Use **PgBouncer** (recommended - handles connection multiplexing efficiently)

**Opsi 3: PgBouncer (HIGHLY RECOMMENDED untuk Production)**

Karena PostgreSQL default hanya 100 connections, **PgBouncer adalah solusi terbaik** untuk production dengan banyak tenants:

```
Application → PgBouncer → PostgreSQL
  (1000s)      (200)      (100)
```

**Benefits:**
- ✅ **Connection multiplexing**: Multiple app connections share fewer DB connections
- ✅ **Efficient**: Bisa handle 1000+ app connections dengan hanya ~100 DB connections
- ✅ **Transparent**: No code changes needed, hanya change connection string
- ✅ **Production-proven**: Standard solution untuk multi-tenant apps

**Configuration dengan PgBouncer:**

```ini
# pgbouncer.ini
[databases]
landlord = host=localhost port=5432 dbname=landlord
tenant_* = host=localhost port=5432 dbname=*

[pgbouncer]
pool_mode = transaction          # Recommended untuk most apps
max_client_conn = 1000          # Max client connections dari app
default_pool_size = 25          # Connections per database
max_db_connections = 100        # Max total DB connections ke PostgreSQL
reserve_pool_size = 5           # Reserved untuk admin
```

**Dengan PgBouncer:**
- Application bisa punya 1000+ connections ke PgBouncer
- PgBouncer hanya perlu ~100 connections ke PostgreSQL
- **Masalah solved!** ✅

**Alternative: Application-level Connection Sharing** (Kompleks, kurang efisien)

Jika tidak pakai PgBouncer, bisa implement shared pool di app level, tapi ini lebih kompleks:
```go
// Shared connection pool untuk semua tenant databases
type DBConfig struct {
    LandlordMaxConns: 20
    
    // Shared tenant pool (semua tenant DBs share)
    TenantSharedMaxConns: 60   // Shared pool untuk semua tenants
    TenantSharedMinConns: 10
    
    MaxConnsPerTenant: 2       // Max per tenant dari shared pool
}
```

**DBManager Implementation (Updated dengan Robust Configuration):**

```go
// internal/infrastructure/persistence/db_manager.go
package persistence

import (
    "context"
    "fmt"
    "sync"
    "time"
    
    "github.com/jackc/pgx/v5/pgxpool"
    "github.com/rs/zerolog/log"
)

func NewDBManager(config *DBConfig) (*DBManager, error) {
    // Connect ke landlord database dengan dedicated pool
    landlordDSN := fmt.Sprintf(
        "host=%s port=%d user=%s password=%s dbname=%s sslmode=disable",
        config.Host, config.Port, config.User, config.Password, config.LandlordDB,
    )
    
    landlordConfig, err := pgxpool.ParseConfig(landlordDSN)
    if err != nil {
        return nil, fmt.Errorf("failed to parse landlord DSN: %w", err)
    }
    
    landlordConfig.MaxConns = int32(config.LandlordMaxConns)
    landlordConfig.MinConns = int32(config.LandlordMinConns)
    landlordConfig.MaxConnLifetime = config.MaxConnLifetime
    landlordConfig.MaxConnIdleTime = config.MaxConnIdleTime
    landlordConfig.HealthCheckPeriod = config.HealthCheckPeriod
    
    landlordPool, err := pgxpool.NewWithConfig(context.Background(), landlordConfig)
    if err != nil {
        return nil, fmt.Errorf("failed to connect to landlord database: %w", err)
    }
    
    manager := &DBManager{
        landlordPool: landlordPool,
        tenantPools:  make(map[string]*pgxpool.Pool),
        config:       config,
        lastUsed:     make(map[string]time.Time),
        done:         make(chan struct{}),
    }
    
    // Start cleanup goroutine untuk unused tenant pools
    manager.startCleanup()
    
    return manager, nil
}

func (dm *DBManager) GetTenantPool(ctx context.Context, databaseName string) (*pgxpool.Pool, error) {
    dm.mu.RLock()
    pool, exists := dm.tenantPools[databaseName]
    dm.mu.RUnlock()
    
    if exists {
        dm.mu.Lock()
        dm.lastUsed[databaseName] = time.Now()
        dm.mu.Unlock()
        return pool, nil
    }
    
    // Check global limits
    dm.mu.Lock()
    defer dm.mu.Unlock()
    
    // Check max tenant pools limit
    if len(dm.tenantPools) >= dm.config.GlobalMaxTenantPools {
        return nil, fmt.Errorf("max tenant pools limit reached (%d)", dm.config.GlobalMaxTenantPools)
    }
    
    // Estimate total connections (landlord + existing tenants + new tenant)
    estimatedTotal := int(dm.landlordPool.Stat().TotalConns())
    for _, pool := range dm.tenantPools {
        estimatedTotal += int(pool.Stat().TotalConns())
    }
    estimatedTotal += dm.config.TenantMaxConns
    
    // Check global total connections limit
    if estimatedTotal > dm.config.GlobalMaxTotalConns {
        log.Warn().
            Int("estimated_total", estimatedTotal).
            Int("max_allowed", dm.config.GlobalMaxTotalConns).
            Msg("approaching global connection limit, consider cleanup")
        
        // Try to cleanup unused pools first
        dm.cleanupUnusedPools()
        
        // Re-check
        estimatedTotal = int(dm.landlordPool.Stat().TotalConns())
        for _, pool := range dm.tenantPools {
            estimatedTotal += int(pool.Stat().TotalConns())
        }
        estimatedTotal += dm.config.TenantMaxConns
        
        if estimatedTotal > dm.config.GlobalMaxTotalConns {
            return nil, fmt.Errorf("global connection limit exceeded: %d > %d", 
                estimatedTotal, dm.config.GlobalMaxTotalConns)
        }
    }
    
    // Double check after acquiring lock
    if pool, exists := dm.tenantPools[databaseName]; exists {
        return pool, nil
    }
    
    // Create new tenant pool dengan smaller pool size
    tenantDSN := fmt.Sprintf(
        "host=%s port=%d user=%s password=%s dbname=%s sslmode=disable",
        dm.config.Host, dm.config.Port, dm.config.User, dm.config.Password, databaseName,
    )
    
    tenantConfig, err := pgxpool.ParseConfig(tenantDSN)
    if err != nil {
        return nil, fmt.Errorf("failed to parse tenant DSN: %w", err)
    }
    
    tenantConfig.MaxConns = int32(dm.config.TenantMaxConns)
    tenantConfig.MinConns = int32(dm.config.TenantMinConns)
    tenantConfig.MaxConnLifetime = dm.config.MaxConnLifetime
    tenantConfig.MaxConnIdleTime = dm.config.MaxConnIdleTime
    tenantConfig.HealthCheckPeriod = dm.config.HealthCheckPeriod
    
    pool, err = pgxpool.NewWithConfig(ctx, tenantConfig)
    if err != nil {
        return nil, fmt.Errorf("failed to connect to tenant database %s: %w", databaseName, err)
    }
    
    dm.tenantPools[databaseName] = pool
    dm.lastUsed[databaseName] = time.Now()
    
    log.Info().
        Str("database", databaseName).
        Int("max_conns", dm.config.TenantMaxConns).
        Msg("created tenant connection pool")
    
    return pool, nil
}

// cleanupUnusedPools removes tenant pools that haven't been used recently
func (dm *DBManager) cleanupUnusedPools() {
    cutoff := time.Now().Add(-30 * time.Minute) // 30 minutes idle
    
    for dbName, lastUsed := range dm.lastUsed {
        if lastUsed.Before(cutoff) {
            if pool, ok := dm.tenantPools[dbName]; ok {
                pool.Close()
                delete(dm.tenantPools, dbName)
                delete(dm.lastUsed, dbName)
                
                log.Info().
                    Str("database", dbName).
                    Msg("closed unused tenant connection pool")
            }
        }
    }
}

// startCleanup starts background goroutine untuk periodic cleanup
func (dm *DBManager) startCleanup() {
    dm.cleanupTicker = time.NewTicker(5 * time.Minute)
    
    go func() {
        for {
            select {
            case <-dm.cleanupTicker.C:
                dm.mu.Lock()
                dm.cleanupUnusedPools()
                dm.mu.Unlock()
            case <-dm.done:
                return
            }
        }
    }()
}

// GetStats returns connection pool statistics
func (dm *DBManager) GetStats() map[string]interface{} {
    dm.mu.RLock()
    defer dm.mu.RUnlock()
    
    landlordStats := dm.landlordPool.Stat()
    
    tenantStats := make(map[string]interface{})
    totalTenantConns := int32(0)
    
    for dbName, pool := range dm.tenantPools {
        stats := pool.Stat()
        tenantStats[dbName] = map[string]interface{}{
            "total_conns":  stats.TotalConns(),
            "acquired":     stats.AcquiredConns(),
            "idle":         stats.IdleConns(),
            "max_conns":    stats.MaxConns(),
        }
        totalTenantConns += stats.TotalConns()
    }
    
    return map[string]interface{}{
        "landlord": map[string]interface{}{
            "total_conns":  landlordStats.TotalConns(),
            "acquired":     landlordStats.AcquiredConns(),
            "idle":         landlordStats.IdleConns(),
            "max_conns":    landlordStats.MaxConns(),
        },
        "tenants": map[string]interface{}{
            "pool_count":      len(dm.tenantPools),
            "total_conns":     totalTenantConns,
            "per_pool_stats": tenantStats,
        },
        "total_connections": landlordStats.TotalConns() + totalTenantConns,
    }
}

func (dm *DBManager) Close() {
    close(dm.done)
    if dm.cleanupTicker != nil {
        dm.cleanupTicker.Stop()
    }
    
    dm.landlordPool.Close()
    dm.mu.Lock()
    defer dm.mu.Unlock()
    for _, pool := range dm.tenantPools {
        pool.Close()
    }
}
```

**Recommended Environment Variables:**

```bash
# Database Configuration
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=secret
DB_LANDLORD_NAME=landlord

# Connection Pool Configuration
# ⚠️ IMPORTANT: PostgreSQL default max_connections = 100
# Adjust berdasarkan max_connections PostgreSQL Anda!

# Landlord pool (dedicated, larger)
DB_LANDLORD_MAX_CONNS=20      # Untuk max_connections=100 (default)
DB_LANDLORD_MIN_CONNS=3

# Tenant pools (per tenant, smaller - HARUS kecil karena limited connections)
DB_TENANT_MAX_CONNS=3         # Per tenant database (small!)
DB_TENANT_MIN_CONNS=1         # Per tenant database

# Global limits (protection - HARUS < max_connections, biarkan buffer)
DB_GLOBAL_MAX_TOTAL_CONNS=80   # Total connections limit (untuk max_connections=100)
DB_GLOBAL_MAX_TENANT_POOLS=20  # Max tenant pools (20 × 3 + 20 = 80)

# ⚠️ PRODUCTION: Increase PostgreSQL max_connections atau gunakan PgBouncer!
# Jika max_connections=200: DB_LANDLORD_MAX_CONNS=30, DB_TENANT_MAX_CONNS=3, DB_GLOBAL_MAX_TOTAL_CONNS=180

# Connection lifecycle
DB_MAX_CONN_LIFETIME=30m
DB_MAX_CONN_IDLE_TIME=5m
DB_HEALTH_CHECK_PERIOD=1m
```

**Best Practices untuk Single Instance:**

1. ✅ **Very small tenant pools**: 3 connections per tenant (bukan 100 atau 10!)
2. ✅ **Moderate landlord pool**: 20 connections (dengan max_connections=100)
3. ✅ **Global connection limit**: HARUS < max_connections (buffer 20 untuk admin)
4. ✅ **Pool cleanup**: Auto-cleanup unused tenant pools after 30 min idle
5. ✅ **Connection tracking**: Monitor total connections vs max_connections
6. ✅ **Graceful degradation**: Reject new pools jika limit tercapai
7. ✅ **Production recommendation**: Increase max_connections atau gunakan PgBouncer

**Alternative: PgBouncer (Recommended untuk Production)**

Untuk production dengan banyak tenants, pertimbangkan **PgBouncer** sebagai connection pooler:

```
Application → PgBouncer → PostgreSQL
                     ↓
          Connection pooling layer
          (manages connections efficiently)
```

**Benefits:**
- ✅ **Connection sharing**: Multiple app connections share DB connections
- ✅ **Better resource utilization**: Fewer actual DB connections
- ✅ **Transparent**: No code changes needed
- ✅ **Production-ready**: Widely used untuk multi-tenant apps

**Configuration Summary:**

| Scenario | PostgreSQL max_connections | App Pool Config | Total (20 tenants) | Notes |
|----------|---------------------------|-----------------|--------------------|-------|
| **Development** | 100 (default) | Landlord: 10, Tenant: 3 | ~70 | OK untuk testing |
| **Small Production** (< 10 tenants) | 100 (default) | Landlord: 20, Tenant: 3, Max: 80 | ~50 | Perlu monitor |
| **Medium Production** (10-50 tenants) | **200-300** (increased) | Landlord: 30, Tenant: 3, Max: 180 | ~120 | **WAJIB increase max_connections** |
| **Large Production** (50+ tenants) | 100-200 + **PgBouncer** | Landlord: 30, Tenant: 3 | PgBouncer manages | **PgBouncer highly recommended** |

**⚠️ Critical Points:**
- Default PostgreSQL `max_connections = 100` **TIDAK CUKUP** untuk production multi-tenant
- **WAJIB increase** `max_connections` atau gunakan **PgBouncer** untuk production
- Setiap connection menggunakan ~10MB RAM, jadi jangan set terlalu tinggi tanpa cukup memory

**PostgreSQL Instance Configuration:**

⚠️ **CRITICAL:** PostgreSQL default `max_connections = 100` **TIDAK CUKUP** untuk multi-tenant production!

**Untuk Production, WAJIB configure:**

```sql
-- postgresql.conf

# Connection settings (CRITICAL untuk multi-tenant)
max_connections = 200              # Minimum untuk production (bisa 300-500 tergantung resources)
                                   # Default: 100 (TIDAK CUKUP untuk multi-tenant!)

# Memory settings (adjusted untuk increased connections)
# ⚠️ Warning: Setiap connection ~10MB memory!
shared_buffers = 256MB             # ~1MB per connection rule of thumb
work_mem = 2MB                     # Reduced karena banyak connections
maintenance_work_mem = 64MB
effective_cache_size = 1GB

# Connection timeouts
statement_timeout = 30s
idle_in_transaction_session_timeout = 10m
```

**Rekomendasi max_connections berdasarkan Server Resources:**

| Server RAM | Recommended max_connections | Max Tenants (3 conns/tenant) | Notes |
|------------|----------------------------|------------------------------|-------|
| 2GB | 100-150 | ~20 tenants | Default, terbatas |
| 4GB | 150-250 | ~40 tenants | Moderate |
| 8GB | 250-400 | ~80 tenants | Good for multi-tenant |
| 16GB+ | 400-600 | ~130 tenants | Large scale |

**Formula kasar:** `max_connections ≈ (RAM - 1GB) / 10MB`

**⚠️ Important:**
- Setiap connection menggunakan memory (~10MB per connection idle)
- Jangan set terlalu tinggi tanpa cukup RAM
- Monitor connection usage: `SELECT count(*) FROM pg_stat_activity;`
- Gunakan **PgBouncer** jika butuh lebih dari 500 connections

### 3.3 Monitoring PostgreSQL Connections

**Cara Melihat Global Limit max_connections:**

```sql
-- 1. Lihat max_connections setting (GLOBAL LIMIT untuk seluruh instance)
SHOW max_connections;

-- Atau query dari system catalog
SELECT setting, unit, short_desc
FROM pg_settings 
WHERE name = 'max_connections';

-- Hasil contoh:
-- max_connections | integer | Sets the maximum number of concurrent connections.
-- 100              |         | (default value)
```

**Cara Melihat Current Active Connections:**

```sql
-- 2. Total current active connections
SELECT count(*) as current_connections
FROM pg_stat_activity;

-- 3. Available connections (max - current)
SELECT 
    setting::int as max_connections,
    (SELECT count(*) FROM pg_stat_activity) as current_connections,
    setting::int - (SELECT count(*) FROM pg_stat_activity) as available_connections
FROM pg_settings 
WHERE name = 'max_connections';

-- 4. Connection usage percentage
SELECT 
    setting::int as max_connections,
    (SELECT count(*) FROM pg_stat_activity) as current_connections,
    ROUND(
        (SELECT count(*) FROM pg_stat_activity)::numeric / setting::numeric * 100, 
        2
    ) as usage_percentage
FROM pg_settings 
WHERE name = 'max_connections';
```

**Cara Melihat Connections per Database:**

```sql
-- 5. Connections grouped by database (penting untuk multi-tenant!)
SELECT 
    datname as database_name,
    count(*) as connections,
    count(*) FILTER (WHERE state = 'active') as active,
    count(*) FILTER (WHERE state = 'idle') as idle,
    count(*) FILTER (WHERE state = 'idle in transaction') as idle_in_transaction
FROM pg_stat_activity
WHERE datname IS NOT NULL
GROUP BY datname
ORDER BY connections DESC;

-- Hasil contoh:
-- database_name | connections | active | idle | idle_in_transaction
-- landlord      | 18          | 2      | 15   | 1
-- tenant_1      | 3           | 1      | 2    | 0
-- tenant_2      | 3           | 0      | 3    | 0
-- tenant_3      | 2           | 1      | 1    | 0
```

**Cara Melihat Connections per User/Application:**

```sql
-- 6. Connections grouped by user
SELECT 
    usename as username,
    count(*) as connections,
    count(*) FILTER (WHERE state = 'active') as active,
    count(*) FILTER (WHERE state = 'idle') as idle
FROM pg_stat_activity
WHERE usename IS NOT NULL
GROUP BY usename
ORDER BY connections DESC;

-- 7. Connections grouped by application name (jika set di connection string)
SELECT 
    application_name,
    count(*) as connections,
    count(*) FILTER (WHERE state = 'active') as active
FROM pg_stat_activity
WHERE application_name IS NOT NULL
GROUP BY application_name
ORDER BY connections DESC;
```

**Cara Melihat Detailed Connection Info:**

```sql
-- 8. Detail semua connections dengan query info
SELECT 
    pid,
    usename,
    datname as database,
    application_name,
    client_addr,
    state,
    query_start,
    state_change,
    wait_event_type,
    wait_event,
    query
FROM pg_stat_activity
WHERE datname IS NOT NULL
ORDER BY datname, state;

-- 9. Long-running queries (bisa blocking connections)
SELECT 
    pid,
    datname as database,
    usename,
    state,
    now() - query_start as duration,
    query
FROM pg_stat_activity
WHERE state != 'idle'
    AND now() - query_start > interval '5 seconds'
ORDER BY duration DESC;
```

**Monitoring Query untuk Multi-Tenant Setup:**

```sql
-- 10. Comprehensive connection summary untuk multi-tenant monitoring
WITH connection_stats AS (
    SELECT 
        datname as database_name,
        count(*) as total_connections,
        count(*) FILTER (WHERE state = 'active') as active_connections,
        count(*) FILTER (WHERE state = 'idle') as idle_connections,
        count(*) FILTER (WHERE state = 'idle in transaction') as idle_in_transaction
    FROM pg_stat_activity
    WHERE datname IS NOT NULL
    GROUP BY datname
),
max_conns AS (
    SELECT setting::int as max_connections
    FROM pg_settings 
    WHERE name = 'max_connections'
)
SELECT 
    cs.database_name,
    cs.total_connections,
    cs.active_connections,
    cs.idle_connections,
    cs.idle_in_transaction,
    mc.max_connections as instance_max_connections,
    (SELECT count(*) FROM pg_stat_activity) as instance_total_connections,
    ROUND(
        (SELECT count(*) FROM pg_stat_activity)::numeric / mc.max_connections::numeric * 100, 
        2
    ) as instance_usage_percentage
FROM connection_stats cs
CROSS JOIN max_conns mc
ORDER BY cs.total_connections DESC;
```

**Command Line (psql):**

```bash
# Connect ke PostgreSQL
psql -h localhost -U postgres -d landlord

# Check max_connections
SHOW max_connections;

# Check current connections
SELECT count(*) FROM pg_stat_activity;

# Quick overview
SELECT 
    datname,
    count(*) 
FROM pg_stat_activity 
GROUP BY datname;
```

**Monitoring dari Go Application:**

```go
// internal/infrastructure/persistence/db_manager.go

// CheckPostgreSQLConnections returns PostgreSQL connection stats
func (dm *DBManager) CheckPostgreSQLConnections(ctx context.Context) (map[string]interface{}, error) {
    // Query max_connections
    var maxConns int
    err := dm.landlordPool.QueryRow(ctx, "SHOW max_connections").Scan(&maxConns)
    if err != nil {
        return nil, err
    }
    
    // Query current connections
    var currentConns int
    err = dm.landlordPool.QueryRow(ctx, "SELECT count(*) FROM pg_stat_activity").Scan(&currentConns)
    if err != nil {
        return nil, err
    }
    
    // Query per database
    rows, err := dm.landlordPool.Query(ctx, `
        SELECT 
            datname,
            count(*) as connections,
            count(*) FILTER (WHERE state = 'active') as active
        FROM pg_stat_activity
        WHERE datname IS NOT NULL
        GROUP BY datname
        ORDER BY connections DESC
    `)
    if err != nil {
        return nil, err
    }
    defer rows.Close()
    
    var dbStats []map[string]interface{}
    for rows.Next() {
        var dbName string
        var conns, active int
        if err := rows.Scan(&dbName, &conns, &active); err != nil {
            return nil, err
        }
        dbStats = append(dbStats, map[string]interface{}{
            "database": dbName,
            "connections": conns,
            "active": active,
        })
    }
    
    availableConns := maxConns - currentConns
    usagePercent := float64(currentConns) / float64(maxConns) * 100
    
    return map[string]interface{}{
        "max_connections": maxConns,
        "current_connections": currentConns,
        "available_connections": availableConns,
        "usage_percentage": fmt.Sprintf("%.2f%%", usagePercent),
        "per_database": dbStats,
    }, nil
}
```

**Alerting Threshold:**

```sql
-- Query untuk monitoring/alerting (contoh: alert jika > 80% usage)
SELECT 
    setting::int as max_connections,
    (SELECT count(*) FROM pg_stat_activity) as current_connections,
    ROUND(
        (SELECT count(*) FROM pg_stat_activity)::numeric / setting::numeric * 100, 
        2
    ) as usage_percentage,
    CASE 
        WHEN (SELECT count(*) FROM pg_stat_activity)::numeric / setting::numeric > 0.8 
        THEN 'WARNING: High connection usage!'
        WHEN (SELECT count(*) FROM pg_stat_activity)::numeric / setting::numeric > 0.9 
        THEN 'CRITICAL: Very high connection usage!'
        ELSE 'OK'
    END as status
FROM pg_settings 
WHERE name = 'max_connections';
```

**Monitoring Connection Usage:**

```go
// Add health check endpoint untuk monitor connections
func (dm *DBManager) GetConnectionStats() map[string]interface{} {
    stats := make(map[string]interface{})
    
    // Landlord stats
    landlordStats := dm.landlordPool.Stat()
    stats["landlord"] = map[string]interface{}{
        "total":  landlordStats.TotalConns(),
        "idle":   landlordStats.IdleConns(),
        "in_use": landlordStats.AcquiredConns(),
    }
    
    // Tenant stats
    totalTenantConns := int32(0)
    tenantStats := make(map[string]interface{})
    dm.mu.RLock()
    for dbName, pool := range dm.tenantPools {
        poolStats := pool.Stat()
        tenantStats[dbName] = map[string]interface{}{
            "total":  poolStats.TotalConns(),
            "idle":   poolStats.IdleConns(),
            "in_use": poolStats.AcquiredConns(),
        }
        totalTenantConns += poolStats.TotalConns()
    }
    dm.mu.RUnlock()
    
    stats["tenants"] = map[string]interface{}{
        "pool_count": len(dm.tenantPools),
        "total_conns": totalTenantConns,
        "per_pool": tenantStats,
    }
    
    stats["total_all"] = landlordStats.TotalConns() + totalTenantConns
    
    return stats
}
```

### 3.2 Query Patterns

#### Corporate Lookup (Landlord Database)

**SQL Queries untuk sqlc** (diletakkan di `sqlc/queries/corporate.sql`):

```sql
-- name: GetCorporateByID :one
-- Schema: landlord database (sqlc/schema/landlord/corporates.sql)
SELECT id, name, domain, database, logo, logo_typography, logo_icon, 
       address, status, created_at, updated_at
FROM corporates
WHERE id = $1;
```

```sql
-- name: GetCorporateByIDAndStatus :one
-- Schema: landlord database
SELECT id, name, domain, database, logo, logo_typography, logo_icon,
       address, status, created_at, updated_at
FROM corporates
WHERE id = $1 AND status = $2;
```

**Note**: 
- SQL queries didefinisikan di `sqlc/queries/landlord/corporate.sql` (untuk landlord database)
- Schema didefinisikan di `sqlc/schema/landlord/corporates.sql`
- sqlc akan generate Go code di `internal/infrastructure/persistence/postgres/queries/`
- Repository implementation menggunakan generated queries (`queries.Queries`), bukan raw SQL
- Semua query harus menggunakan sqlc untuk type safety dan consistency

#### Single Record Query (Tenant Database)
```sql
-- name: GetTenantByID :one
SELECT id, uuid, name, subdomain, domain, is_active, created_at, updated_at
FROM tenants
WHERE id = $1 AND deleted_at IS NULL;
```

#### Multiple Records Query
```sql
-- name: ListTenants :many
SELECT id, uuid, name, subdomain, domain, is_active, created_at, updated_at
FROM tenants
WHERE deleted_at IS NULL
ORDER BY created_at DESC
LIMIT $1 OFFSET $2;
```

#### Count Query
```sql
-- name: CountTenants :one
SELECT COUNT(*) FROM tenants WHERE deleted_at IS NULL;
```

#### Exists Query
```sql
-- name: ExistsTenantBySubdomain :one
SELECT EXISTS(
    SELECT 1 FROM tenants 
    WHERE subdomain = $1 
    AND deleted_at IS NULL 
    AND ($2::bigint IS NULL OR id != $2)
);
```

### 3.3 Tenant Context Switching

**Workflow:**
1. Request datang dengan header `X-Tenant-Id`
2. Middleware extract `X-Tenant-Id` dari header
3. Query `corporates` table di landlord database untuk mendapatkan `database` name
4. Switch connection ke tenant database tersebut
5. Store tenant context di request context
6. Handler menggunakan tenant database connection

**Implementation:**

```go
// internal/domain/corporate/entity.go
package corporate

import (
    "time"
    "github.com/google/uuid"
)

type Corporate struct {
    ID            uuid.UUID
    Name          string
    Domain        string
    Database      string  // Nama database tenant
    Logo          *string
    LogoTypography *string
    LogoIcon      *string
    Address       string
    Status        bool
    CreatedAt     time.Time
    UpdatedAt     time.Time
}

func (c *Corporate) IsActive() bool {
    return c.Status
}

func (c *Corporate) GetDatabaseName() string {
    return c.Database
}
```

```go
// internal/domain/corporate/repository.go
package corporate

import (
    "context"
    "github.com/google/uuid"
)

type Repository interface {
    FindByID(ctx context.Context, id uuid.UUID) (*Corporate, error)
    FindByIDAndStatus(ctx context.Context, id uuid.UUID, status bool) (*Corporate, error)
}
```

```go
// internal/infrastructure/persistence/postgres/corporate_repository.go
package postgres

import (
    "context"
    
    "github.com/google/uuid"
    "github.com/jackc/pgx/v5"
    "github.com/jackc/pgx/v5/pgxpool"
    "go-multitenant/internal/domain/corporate"
    "go-multitenant/internal/infrastructure/persistence/postgres/queries"
)

type corporateRepository struct {
    q *queries.Queries // sqlc-generated queries
}

func NewCorporateRepository(pool *pgxpool.Pool) corporate.Repository {
    // Jika menggunakan separate packages:
    // q := queries.New(pool) // dari queries/landlord
    
    // Atau jika semua di satu package:
    return &corporateRepository{
        q: queries.New(pool), // dari queries (shared)
    }
}

func (r *corporateRepository) FindByID(ctx context.Context, id uuid.UUID) (*corporate.Corporate, error) {
    // Menggunakan sqlc-generated query
    row, err := r.q.GetCorporateByID(ctx, id)
    if err != nil {
        // pgx menggunakan pgx.ErrNoRows, bukan sql.ErrNoRows
        if err == pgx.ErrNoRows {
            return nil, corporate.ErrCorporateNotFound
        }
        return nil, err
    }
    
    // Map dari sqlc model ke domain entity
    return &corporate.Corporate{
        ID:            row.ID,
        Name:          row.Name,
        Domain:        row.Domain,
        Database:      row.Database,
        Logo:          row.Logo,
        LogoTypography: row.LogoTypography,
        LogoIcon:      row.LogoIcon,
        Address:       row.Address,
        Status:        row.Status,
        CreatedAt:     row.CreatedAt,
        UpdatedAt:     row.UpdatedAt,
    }, nil
}

func (r *corporateRepository) FindByIDAndStatus(ctx context.Context, id uuid.UUID, status bool) (*corporate.Corporate, error) {
    // Menggunakan sqlc-generated query
    row, err := r.q.GetCorporateByIDAndStatus(ctx, queries.GetCorporateByIDAndStatusParams{
        ID:     id,
        Status: status,
    })
    if err != nil {
        // pgx menggunakan pgx.ErrNoRows
        if err == pgx.ErrNoRows {
            return nil, corporate.ErrCorporateNotFound
        }
        return nil, err
    }
    
    // Map dari sqlc model ke domain entity
    return &corporate.Corporate{
        ID:            row.ID,
        Name:          row.Name,
        Domain:        row.Domain,
        Database:      row.Database,
        Logo:          row.Logo,
        LogoTypography: row.LogoTypography,
        LogoIcon:      row.LogoIcon,
        Address:       row.Address,
        Status:        row.Status,
        CreatedAt:     row.CreatedAt,
        UpdatedAt:     row.UpdatedAt,
    }, nil
}
```

```go
// internal/infrastructure/persistence/db_manager.go
package persistence

import (
    "context"
    "fmt"
    "sync"
    
    "github.com/jackc/pgx/v5/pgxpool"
    "github.com/rs/zerolog/log"
    "go-multitenant/internal/domain/corporate"
)

// DBManager manages database connections untuk landlord dan tenant databases
type DBManager struct {
    landlordPool *pgxpool.Pool
    tenantPools  map[string]*pgxpool.Pool // database name -> pool
    mu           sync.RWMutex
    config       *DBConfig
    lastUsed     map[string]time.Time     // Track last usage untuk cleanup
}

type DBConfig struct {
    Host            string
    Port            int
    User            string
    Password        string
    LandlordDB      string
    
    // Landlord pool config (dedicated, larger pool)
    LandlordMaxConns int
    LandlordMinConns int
    
    // Tenant pool config (per tenant database, smaller pools)
    TenantMaxConns   int
    TenantMinConns   int
    
    // Global limits (protection)
    GlobalMaxTotalConns int  // Total connections limit across all pools
    GlobalMaxTenantPools int // Max tenant pools to create
    
    // Connection lifecycle
    MaxConnLifetime time.Duration
    MaxConnIdleTime time.Duration
    HealthCheckPeriod time.Duration
}

func NewDBManager(config *DBConfig) (*DBManager, error) {
    // Connect ke landlord database
    landlordDSN := fmt.Sprintf(
        "host=%s port=%d user=%s password=%s dbname=%s sslmode=disable",
        config.Host, config.Port, config.User, config.Password, config.LandlordDB,
    )
    
    landlordConfig, err := pgxpool.ParseConfig(landlordDSN)
    if err != nil {
        return nil, fmt.Errorf("failed to parse landlord DSN: %w", err)
    }
    
    landlordConfig.MaxConns = int32(config.LandlordMaxConns)
    landlordConfig.MinConns = int32(config.LandlordMinConns)
    landlordConfig.MaxConnLifetime = config.MaxConnLifetime
    landlordConfig.MaxConnIdleTime = config.MaxConnIdleTime
    landlordConfig.HealthCheckPeriod = config.HealthCheckPeriod
    
    landlordPool, err := pgxpool.NewWithConfig(context.Background(), landlordConfig)
    if err != nil {
        return nil, fmt.Errorf("failed to connect to landlord database: %w", err)
    }
    
    return &DBManager{
        landlordPool: landlordPool,
        tenantPools:  make(map[string]*pgxpool.Pool),
        config:       config,
        lastUsed:     make(map[string]time.Time),
    }, nil
}

// GetLandlordPool returns connection pool untuk landlord database
func (dm *DBManager) GetLandlordPool() *pgxpool.Pool {
    return dm.landlordPool
}

// GetTenantPool returns connection pool untuk tenant database
// Creates new connection jika belum ada (dengan limit checking)
func (dm *DBManager) GetTenantPool(ctx context.Context, databaseName string) (*pgxpool.Pool, error) {
    dm.mu.RLock()
    pool, exists := dm.tenantPools[databaseName]
    dm.mu.RUnlock()
    
    if exists {
        // Update last used time
        dm.mu.Lock()
        dm.lastUsed[databaseName] = time.Now()
        dm.mu.Unlock()
        return pool, nil
    }
    
    // Create new connection pool dengan limit checking
    dm.mu.Lock()
    defer dm.mu.Unlock()
    
    // Double check after acquiring lock
    if pool, exists := dm.tenantPools[databaseName]; exists {
        dm.lastUsed[databaseName] = time.Now()
        return pool, nil
    }
    
    // Check max tenant pools limit
    if len(dm.tenantPools) >= dm.config.GlobalMaxTenantPools {
        // Try cleanup unused pools first
        dm.cleanupUnusedPools()
        if len(dm.tenantPools) >= dm.config.GlobalMaxTenantPools {
            return nil, fmt.Errorf("max tenant pools limit reached (%d)", dm.config.GlobalMaxTenantPools)
        }
    }
    
    tenantDSN := fmt.Sprintf(
        "host=%s port=%d user=%s password=%s dbname=%s sslmode=disable",
        dm.config.Host, dm.config.Port, dm.config.User, dm.config.Password, databaseName,
    )
    
    tenantConfig, err := pgxpool.ParseConfig(tenantDSN)
    if err != nil {
        return nil, fmt.Errorf("failed to parse tenant DSN: %w", err)
    }
    
    tenantConfig.MaxConns = int32(dm.config.TenantMaxConns)
    tenantConfig.MinConns = int32(dm.config.TenantMinConns)
    tenantConfig.MaxConnLifetime = dm.config.MaxConnLifetime
    tenantConfig.MaxConnIdleTime = dm.config.MaxConnIdleTime
    tenantConfig.HealthCheckPeriod = dm.config.HealthCheckPeriod
    
    pool, err = pgxpool.NewWithConfig(ctx, tenantConfig)
    if err != nil {
        return nil, fmt.Errorf("failed to connect to tenant database %s: %w", databaseName, err)
    }
    
    dm.tenantPools[databaseName] = pool
    dm.lastUsed[databaseName] = time.Now()
    
    log.Info().
        Str("database", databaseName).
        Int("max_conns", dm.config.TenantMaxConns).
        Int("total_pools", len(dm.tenantPools)).
        Msg("created tenant connection pool")
    
    return pool, nil
}

// cleanupUnusedPools removes tenant pools that haven't been used recently
func (dm *DBManager) cleanupUnusedPools() {
    cutoff := time.Now().Add(-30 * time.Minute) // 30 minutes idle
    
    for dbName, lastUsed := range dm.lastUsed {
        if lastUsed.Before(cutoff) {
            if pool, ok := dm.tenantPools[dbName]; ok {
                pool.Close()
                delete(dm.tenantPools, dbName)
                delete(dm.lastUsed, dbName)
                
                log.Info().
                    Str("database", dbName).
                    Msg("closed unused tenant connection pool")
            }
        }
    }
}

// Close closes all connections
func (dm *DBManager) Close() {
    dm.landlordPool.Close()
    dm.mu.Lock()
    defer dm.mu.Unlock()
    for _, pool := range dm.tenantPools {
        pool.Close()
    }
}
```

```go
// internal/presentation/http/middleware/tenant.go
package middleware

import (
    "context"
    "net/http"
    
    "github.com/google/uuid"
    "github.com/rs/zerolog/log"
    "go-multitenant/internal/domain/corporate"
)

type contextKey string

const (
    tenantContextKey contextKey = "tenant"
)

// TenantContext menyimpan informasi tenant di context
type TenantContext struct {
    CorporateID   uuid.UUID
    DatabaseName  string
    Corporate     *corporate.Corporate
}

// GetTenantContext extracts tenant context dari request context
func GetTenantContext(ctx context.Context) (*TenantContext, bool) {
    tc, ok := ctx.Value(tenantContextKey).(*TenantContext)
    return tc, ok
}

// TenantMiddleware extracts X-Tenant-Id header dan setup tenant context
func TenantMiddleware(
    corporateRepo corporate.Repository,
    dbManager *persistence.DBManager,
) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            // Extract X-Tenant-Id dari header
            tenantIDStr := r.Header.Get("X-Tenant-Id")
            if tenantIDStr == "" {
                http.Error(w, "X-Tenant-Id header is required", http.StatusBadRequest)
                return
            }
            
            tenantID, err := uuid.Parse(tenantIDStr)
            if err != nil {
                http.Error(w, "invalid X-Tenant-Id format", http.StatusBadRequest)
                return
            }
            
            // Query corporate dari landlord database
            corp, err := corporateRepo.FindByIDAndStatus(r.Context(), tenantID, true)
            if err != nil {
                log.Error().Err(err).Str("tenant_id", tenantIDStr).Msg("failed to find corporate")
                if err == corporate.ErrCorporateNotFound {
                    http.Error(w, "tenant not found or inactive", http.StatusNotFound)
                    return
                }
                http.Error(w, "failed to resolve tenant", http.StatusInternalServerError)
                return
            }
            
            // Get tenant database connection
            tenantPool, err := dbManager.GetTenantPool(r.Context(), corp.Database)
            if err != nil {
                log.Error().Err(err).
                    Str("tenant_id", tenantIDStr).
                    Str("database", corp.Database).
                    Msg("failed to connect to tenant database")
                http.Error(w, "tenant database unavailable", http.StatusServiceUnavailable)
                return
            }
            
            // Create tenant context
            tenantCtx := &TenantContext{
                CorporateID:  corp.ID,
                DatabaseName: corp.Database,
                Corporate:    corp,
            }
            
            // Store tenant context dan tenant pool di request context
            ctx := context.WithValue(r.Context(), tenantContextKey, tenantCtx)
            ctx = context.WithValue(ctx, "tenant_pool", tenantPool)
            
            // Add tenant info ke logger context
            log.Ctx(ctx).UpdateContext(func(c zerolog.Context) zerolog.Context {
                return c.
                    Str("tenant_id", tenantIDStr).
                    Str("tenant_db", corp.Database).
                    Str("tenant_name", corp.Name)
            })
            
            next.ServeHTTP(w, r.WithContext(ctx))
        })
    }
}
```

```go
// internal/presentation/http/middleware/tenant_optional.go
package middleware

// TenantOptionalMiddleware mirip dengan TenantMiddleware, 
// tapi tidak required untuk routes tertentu (misalnya login, health check)
func TenantOptionalMiddleware(
    corporateRepo corporate.Repository,
    dbManager *persistence.DBManager,
) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            tenantIDStr := r.Header.Get("X-Tenant-Id")
            if tenantIDStr == "" {
                // Tidak ada tenant ID, continue tanpa tenant context
                next.ServeHTTP(w, r)
                return
            }
            
            // Same logic as TenantMiddleware tapi tidak error jika tidak ada
            // ... (implementation sama seperti TenantMiddleware)
        })
    }
}
```

**Usage di Router:**

```go
// internal/presentation/http/router.go
func NewRouter(
    dbManager *persistence.DBManager,
    corporateRepo corporate.Repository,
    // ... other dependencies
) chi.Router {
    r := chi.NewRouter()
    
    // Public routes (tidak perlu tenant context)
    r.Group(func(r chi.Router) {
        r.Use(middleware.RequestID)
        r.Use(middleware.Logger)
        r.Use(middleware.Recovery)
        
        r.Get("/health", handlers.HealthCheck)
        r.Post("/auth/login", handlers.Login) // Login bisa di landlord DB
    })
    
    // Protected routes (perlu tenant context)
    r.Group(func(r chi.Router) {
        r.Use(middleware.RequestID)
        r.Use(middleware.Logger)
        r.Use(middleware.Recovery)
        r.Use(middleware.Tenant(corporateRepo, dbManager)) // Tenant middleware
        r.Use(middleware.Auth) // Authentication setelah tenant resolved
        
        r.Route("/api/v1", func(r chi.Router) {
            // Tenant-specific routes
            r.Get("/employees", handlers.ListEmployees) // Query dari tenant DB
            r.Post("/employees", handlers.CreateEmployee)
            
            // User routes (query dari landlord DB tapi filtered by tenant)
            r.Get("/users", handlers.ListUsers) // Query dari landlord DB
        })
    })
    
    return r
}
```

**Usage di Handler/Repository:**

```go
// internal/infrastructure/persistence/postgres/employee_repository.go
package postgres

import (
    "context"
    "github.com/jackc/pgx/v5/pgxpool"
    "go-multitenant/internal/infrastructure/persistence/postgres/queries"
)

type employeeRepository struct {
    // Tidak perlu pool di struct, ambil dari context
}

func NewEmployeeRepository() *employeeRepository {
    return &employeeRepository{}
}

// getTenantQueries extracts tenant queries dari context
func getTenantQueries(ctx context.Context) (*queries.Queries, error) {
    pool, ok := ctx.Value("tenant_pool").(*pgxpool.Pool)
    if !ok {
        return nil, errors.New("tenant pool not found in context")
    }
    return queries.New(pool), nil
}

func (r *employeeRepository) List(ctx context.Context) ([]*domain.Employee, error) {
    q, err := getTenantQueries(ctx)
    if err != nil {
        return nil, err
    }
    
    // Menggunakan sqlc-generated query
    rows, err := q.ListEmployees(ctx, queries.ListEmployeesParams{
        Limit:  10,
        Offset: 0,
    })
    if err != nil {
        return nil, err
    }
    
    // Map dari sqlc model ke domain entity
    employees := make([]*domain.Employee, len(rows))
    for i, row := range rows {
        employees[i] = mapToEmployee(row)
    }
    
    return employees, nil
}
```

**SQL Query untuk Employee** (diletakkan di `sqlc/queries/tenant/employee.sql`):

```sql
-- name: ListEmployees :many
SELECT id, user_id, tenant_id, position, department, created_at, updated_at
FROM employee
WHERE tenant_id = $1
ORDER BY created_at DESC
LIMIT $2 OFFSET $3;
```

### 3.4 Transaction Handling

```go
// Begin transaction
tx, err := db.BeginTx(ctx, pgx.TxOptions{})
if err != nil {
    return err
}
defer tx.Rollback(ctx)

// Execute queries within transaction
// ...

// Commit transaction
if err := tx.Commit(ctx); err != nil {
    return err
}
```

## 4. HTTP Server Configuration

### 4.1 Server Settings

```go
server := &http.Server{
    Addr:         ":8080",
    Handler:      router,
    ReadTimeout:  15 * time.Second,
    WriteTimeout: 15 * time.Second,
    IdleTimeout:  60 * time.Second,
    MaxHeaderBytes: 1 << 20, // 1 MB
}
```

### 4.2 Middleware Stack

```go
router.Use(
    middleware.RequestID,      // Add request ID
    middleware.Logger,         // Structured logging
    middleware.Recovery,       // Panic recovery
    middleware.CORS,           // CORS handling
    middleware.Tenant,         // Tenant identification (extracts X-Tenant-Id, switches DB)
    middleware.Auth,           // Authentication (after tenant resolved)
)
```

### 4.3 Route Structure

```go
router.Route("/api/v1", func(r chi.Router) {
    r.Route("/tenants", func(r chi.Router) {
        r.Get("/", handlers.ListTenants)
        r.Post("/", handlers.CreateTenant)
        r.Get("/{uuid}", handlers.GetTenant)
        r.Put("/{uuid}", handlers.UpdateTenant)
        r.Delete("/{uuid}", handlers.DeleteTenant)
    })
    
    r.Route("/users", func(r chi.Router) {
        r.Get("/", handlers.ListUsers)        // Query dari landlord DB
        r.Post("/", handlers.CreateUser)       // Create di landlord DB
        // ...
    })
    
    r.Route("/employees", func(r chi.Router) {
        r.Get("/", handlers.ListEmployees)     // Query dari tenant DB
        r.Post("/", handlers.CreateEmployee)   // Create di tenant DB
        // ...
    })
})
```

## 5. Error Handling

### 5.1 Tenant Context Errors

**Error Types untuk Tenant Context:**

```go
// internal/domain/corporate/errors.go
package corporate

import "errors"

var (
    ErrCorporateNotFound = errors.New("corporate not found")
    ErrCorporateInactive = errors.New("corporate is inactive")
    ErrInvalidTenantID   = errors.New("invalid tenant ID format")
)

// internal/infrastructure/persistence/errors.go
package persistence

import "errors"

var (
    ErrTenantDBNotFound   = errors.New("tenant database not found")
    ErrTenantDBUnavailable = errors.New("tenant database unavailable")
    ErrTenantPoolNotFound = errors.New("tenant pool not found in context")
)
```

**Error Response Format:**

```go
// Presentation layer error handling
func handleTenantError(w http.ResponseWriter, err error) {
    switch {
    case errors.Is(err, corporate.ErrCorporateNotFound):
        http.Error(w, "tenant not found", http.StatusNotFound)
    case errors.Is(err, corporate.ErrCorporateInactive):
        http.Error(w, "tenant is inactive", http.StatusForbidden)
    case errors.Is(err, persistence.ErrTenantDBUnavailable):
        http.Error(w, "tenant database unavailable", http.StatusServiceUnavailable)
    default:
        http.Error(w, "internal server error", http.StatusInternalServerError)
    }
}
```

### 5.2 Error Types

```go
// Domain errors
var (
    ErrTenantNotFound = errors.New("tenant not found")
    ErrInvalidSubdomain = errors.New("invalid subdomain")
)

// Application errors
type ValidationError struct {
    Field   string
    Message string
}

func (e *ValidationError) Error() string {
    return fmt.Sprintf("validation error on field %s: %s", e.Field, e.Message)
}

// Infrastructure errors
type DatabaseError struct {
    Operation string
    Err       error
}

func (e *DatabaseError) Error() string {
    return fmt.Sprintf("database error on %s: %v", e.Operation, e.Err)
}

func (e *DatabaseError) Unwrap() error {
    return e.Err
}
```

### 5.2 Error Response Format

```go
type ErrorResponse struct {
    Error   string            `json:"error"`
    Code    string            `json:"code,omitempty"`
    Details map[string]string `json:"details,omitempty"`
}
```

## 6. Logging Strategy

### 6.1 Structured Logging

```go
// Using zerolog for structured logging (JSON by default)
import "github.com/rs/zerolog/log"

// Simple logging
log.Info().Msg("tenant created")

// With context (for request-scoped logging)
logger := log.With().
    Str("request_id", requestID).
    Uint("tenant_id", tenantID).
    Uint("user_id", userID).
    Logger()

logger.Info().Str("subdomain", subdomain).Msg("tenant created")
logger.Error().Err(err).Msg("failed to create tenant")

// If standard log is sufficient, use structured format manually
log.Printf(`{"level":"info","msg":"%s","request_id":"%s","tenant_id":"%d","time":"%s"}`,
    message, requestID, tenantID, time.Now().Format(time.RFC3339))
```

### 6.2 Log Levels

- **DEBUG**: Detailed information for debugging
- **INFO**: General informational messages
- **WARN**: Warning messages
- **ERROR**: Error messages
- **FATAL**: Critical errors (application exit)

### 6.3 Log Context

```go
type LogContext struct {
    RequestID string
    TenantID  uint
    UserID    uint
    Path      string
    Method    string
}
```

## 7. Testing Strategy

### 7.1 Unit Test Structure

```go
func TestTenant_Activate(t *testing.T) {
    tests := []struct {
        name    string
        tenant  *tenant.Tenant
        wantErr bool
        errMsg  string
    }{
        {
            name:    "successful activation",
            tenant:  createTestTenant(),
            wantErr: false,
        },
        {
            name:    "already active",
            tenant:  createActiveTenant(),
            wantErr: true,
            errMsg:  "tenant is already active",
        },
    }
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            err := tt.tenant.Activate()
            if (err != nil) != tt.wantErr {
                t.Errorf("Activate() error = %v, wantErr %v", err, tt.wantErr)
                return
            }
            if tt.wantErr && err.Error() != tt.errMsg {
                t.Errorf("Activate() error = %v, want %v", err.Error(), tt.errMsg)
            }
        })
    }
}
```

### 7.2 Integration Test Structure

```go
func TestTenantRepository_Integration(t *testing.T) {
    if testing.Short() {
        t.Skip("skipping integration test")
    }
    
    db := setupTestDB(t)
    defer teardownTestDB(t, db)
    
    repo := postgres.NewTenantRepository(db)
    
    t.Run("Create and Find", func(t *testing.T) {
        tenant := createTestTenant()
        err := repo.Save(context.Background(), tenant)
        require.NoError(t, err)
        
        found, err := repo.FindByID(context.Background(), tenant.ID)
        require.NoError(t, err)
        assert.Equal(t, tenant.UUID, found.UUID)
    })
}
```

### 7.3 BDD Test Structure

```gherkin
Feature: Tenant Management
  Scenario: Create a new tenant
    Given I am authenticated
    When I create a tenant with name "Acme Corp" and subdomain "acme"
    Then the tenant should be created successfully
    And the tenant should have UUID
    And the tenant should be active

  Scenario: Create tenant with duplicate subdomain
    Given a tenant with subdomain "acme" exists
    When I create a tenant with subdomain "acme"
    Then I should get an error "subdomain already exists"
```

## 8. Performance Optimization

### 8.1 Database Optimization

- **Indexes**: Proper indexes on frequently queried columns
- **Query analysis**: Use EXPLAIN ANALYZE for slow queries
- **Connection pooling**: Proper pool size
- **Prepared statements**: Automatic by sqlc

### 8.2 HTTP Optimization

- **Keep-alive**: Enable for connection reuse
- **Compression**: gzip for large responses
- **Timeouts**: Appropriate timeouts
- **Rate limiting**: Per-tenant rate limiting

### 8.3 Caching Strategy

```go
// Cache layers
// L1: In-memory (sync.Map)
// L2: Redis (optional)

type Cache interface {
    Get(ctx context.Context, key string) (interface{}, error)
    Set(ctx context.Context, key string, value interface{}, ttl time.Duration) error
    Delete(ctx context.Context, key string) error
}
```

## 9. Security

### 9.1 Authentication

```go
// JWT token structure
type Claims struct {
    UserID     uint   `json:"user_id"`
    TenantID   uint   `json:"tenant_id"`
    Email      string `json:"email"`
    jwt.RegisteredClaims
}
```

### 9.2 Password Hashing

```go
// Use bcrypt or argon2
import "golang.org/x/crypto/bcrypt"

func HashPassword(password string) (string, error) {
    bytes, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.DefaultCost)
    return string(bytes), err
}
```

### 9.3 Input Validation

```go
// Validate all inputs
func ValidateCreateTenantDTO(dto CreateTenantDTO) error {
    if dto.Name == "" {
        return errors.New("name is required")
    }
    if len(dto.Name) < 3 || len(dto.Name) > 100 {
        return errors.New("name must be between 3 and 100 characters")
    }
    // ... more validations
    return nil
}
```

## 10. Deployment

### 10.1 Dockerfile

```dockerfile
# Build stage
FROM golang:1.25-alpine AS builder
WORKDIR /app
COPY go.mod go.sum ./
RUN go mod download
COPY . .
RUN CGO_ENABLED=0 GOOS=linux go build -o /app/server ./cmd/api

# Runtime stage
FROM alpine:latest
RUN apk --no-cache add ca-certificates
WORKDIR /root/
COPY --from=builder /app/server .
EXPOSE 8080
USER nonroot:nonroot
CMD ["./server"]
```

### 10.2 Environment Variables

**Configuration Strategy:**
- **Local Development**: Gunakan `godotenv` untuk membaca dari `.env` file
- **Production**: Gunakan environment variables langsung dari OS (diset oleh orchestrator/container)

**Implementation:**

```go
// internal/infrastructure/config/config.go
package config

import (
    "os"
    "github.com/joho/godotenv"
)

func Load() error {
    // Load .env file only in local development
    if env := os.Getenv("ENV"); env == "" || env == "local" || env == "development" {
        if err := godotenv.Load(); err != nil {
            // .env file is optional, don't fail if it doesn't exist
            return nil
        }
    }
    return nil
}

func Get(key string) string {
    return os.Getenv(key)
}
```

**Usage in main.go:**

```go
func main() {
    // Load config (loads .env in local, uses OS env in production)
    if err := config.Load(); err != nil {
        log.Fatal().Err(err).Msg("failed to load config")
    }
    
    // Get config values
    port := config.Get("PORT")
    dbHost := config.Get("DB_HOST")
    // ...
}
```

**Available Environment Variables:**

```bash
# Server
PORT=8080
ENV=production  # local, development, staging, production

# Database
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=secret
DB_NAME=multitenant_db

# JWT
JWT_SECRET=your-secret-key
JWT_EXPIRY=24h

# Optional
REDIS_URL=redis://localhost:6379
RABBITMQ_URL=amqp://guest:guest@localhost:5672/
```

**Local Development (.env file):**
```bash
# .env (gitignored, use .env.example as template)
ENV=local
PORT=8080
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=dev_password
DB_NAME=multitenant_dev
JWT_SECRET=dev-secret-key
```

**Production (Environment Variables):**
- Set melalui Kubernetes ConfigMap/Secrets
- Set melalui Docker environment variables
- Set melalui cloud platform (GCP, AWS, Azure) environment configuration
- Tidak perlu .env file di production

### 10.3 Secret Management

**Strategi Secret Management:**
- **Local Development**: Gunakan `.env` file (gitignored) untuk secrets
- **Production**: Gunakan external secret manager (Google Secret Manager / HashiCorp Vault)
- **Hybrid**: Environment variables untuk non-sensitive config, Secret Manager untuk sensitive data

**Secret Manager Options:**

| Option | Use Case | Pros |
|--------|----------|------|
| **Google Secret Manager** | GCP deployments | Native GCP integration, automatic rotation, IAM-based access |
| **HashiCorp Vault** | Multi-cloud, on-premise | Flexible, supports many auth methods, dynamic secrets |
| **Kubernetes Secrets** | Kubernetes deployments | Simple, built-in, encrypted at rest |
| **AWS Secrets Manager** | AWS deployments | Native AWS integration, automatic rotation |

**Implementation Pattern dengan Interface:**

```go
// internal/infrastructure/config/secrets.go
package config

import (
    "context"
    "os"
)

// SecretManager interface untuk abstraction
type SecretManager interface {
    GetSecret(ctx context.Context, key string) (string, error)
    GetSecrets(ctx context.Context, keys []string) (map[string]string, error)
}

// NoOpSecretManager untuk local development (reads from env)
type NoOpSecretManager struct{}

func (n *NoOpSecretManager) GetSecret(ctx context.Context, key string) (string, error) {
    val := os.Getenv(key)
    if val == "" {
        return "", ErrSecretNotFound
    }
    return val, nil
}

func (n *NoOpSecretManager) GetSecrets(ctx context.Context, keys []string) (map[string]string, error) {
    result := make(map[string]string)
    for _, key := range keys {
        val := os.Getenv(key)
        if val != "" {
            result[key] = val
        }
    }
    return result, nil
}
```

**Google Secret Manager Implementation:**

```go
// internal/infrastructure/config/gcp_secrets.go
package config

import (
    "context"
    secretmanager "cloud.google.com/go/secretmanager/apiv1"
    "cloud.google.com/go/secretmanager/apiv1/secretmanagerpb"
    "github.com/rs/zerolog/log"
)

type GCPSecretManager struct {
    client *secretmanager.Client
    projectID string
}

func NewGCPSecretManager(ctx context.Context, projectID string) (*GCPSecretManager, error) {
    client, err := secretmanager.NewClient(ctx)
    if err != nil {
        return nil, err
    }
    return &GCPSecretManager{
        client: client,
        projectID: projectID,
    }, nil
}

func (g *GCPSecretManager) GetSecret(ctx context.Context, secretName string) (string, error) {
    name := "projects/" + g.projectID + "/secrets/" + secretName + "/versions/latest"
    result, err := g.client.AccessSecretVersion(ctx, &secretmanagerpb.AccessSecretVersionRequest{
        Name: name,
    })
    if err != nil {
        log.Error().Err(err).Str("secret", secretName).Msg("failed to get secret from GCP")
        return "", err
    }
    return string(result.Payload.Data), nil
}

func (g *GCPSecretManager) GetSecrets(ctx context.Context, keys []string) (map[string]string, error) {
    result := make(map[string]string)
    for _, key := range keys {
        val, err := g.GetSecret(ctx, key)
        if err != nil {
            return nil, err
        }
        result[key] = val
    }
    return result, nil
}

func (g *GCPSecretManager) Close() error {
    return g.client.Close()
}
```

**HashiCorp Vault Implementation:**

```go
// internal/infrastructure/config/vault_secrets.go
package config

import (
    "context"
    "github.com/hashicorp/vault/api"
    "github.com/rs/zerolog/log"
)

type VaultSecretManager struct {
    client *api.Client
    pathPrefix string // e.g., "secret/data/app"
}

func NewVaultSecretManager(addr, token, pathPrefix string) (*VaultSecretManager, error) {
    config := &api.Config{
        Address: addr,
    }
    client, err := api.NewClient(config)
    if err != nil {
        return nil, err
    }
    client.SetToken(token)
    
    return &VaultSecretManager{
        client: client,
        pathPrefix: pathPrefix,
    }, nil
}

func (v *VaultSecretManager) GetSecret(ctx context.Context, key string) (string, error) {
    path := v.pathPrefix + "/" + key
    secret, err := v.client.Logical().ReadWithContext(ctx, path)
    if err != nil {
        log.Error().Err(err).Str("secret", key).Msg("failed to get secret from Vault")
        return "", err
    }
    if secret == nil || secret.Data == nil {
        return "", ErrSecretNotFound
    }
    
    // Vault KV v2 stores data in data.data
    if data, ok := secret.Data["data"].(map[string]interface{}); ok {
        if value, ok := data["value"].(string); ok {
            return value, nil
        }
    }
    
    // Fallback for KV v1 or direct value
    if value, ok := secret.Data["value"].(string); ok {
        return value, nil
    }
    
    return "", ErrSecretNotFound
}

func (v *VaultSecretManager) GetSecrets(ctx context.Context, keys []string) (map[string]string, error) {
    result := make(map[string]string)
    for _, key := range keys {
        val, err := v.GetSecret(ctx, key)
        if err != nil {
            return nil, err
        }
        result[key] = val
    }
    return result, nil
}
```

**Enhanced Config Loading dengan Secret Manager:**

```go
// internal/infrastructure/config/config.go (enhanced)
package config

import (
    "context"
    "os"
    "github.com/joho/godotenv"
    "github.com/rs/zerolog/log"
)

type Config struct {
    secretManager SecretManager
    cache map[string]string
}

func NewConfig(ctx context.Context) (*Config, error) {
    cfg := &Config{
        cache: make(map[string]string),
    }
    
    env := os.Getenv("ENV")
    
    // Load .env untuk local development
    if env == "" || env == "local" || env == "development" {
        if err := godotenv.Load(); err != nil {
            log.Info().Msg(".env file not found, using environment variables")
        }
        cfg.secretManager = &NoOpSecretManager{}
        return cfg, nil
    }
    
    // Production: Initialize secret manager based on configuration
    secretManagerType := os.Getenv("SECRET_MANAGER_TYPE") // "gcp", "vault", "env"
    
    switch secretManagerType {
    case "gcp":
        projectID := os.Getenv("GCP_PROJECT_ID")
        if projectID == "" {
            log.Warn().Msg("GCP_PROJECT_ID not set, falling back to env vars")
            cfg.secretManager = &NoOpSecretManager{}
            break
        }
        sm, err := NewGCPSecretManager(ctx, projectID)
        if err != nil {
            log.Error().Err(err).Msg("failed to init GCP secret manager, falling back to env vars")
            cfg.secretManager = &NoOpSecretManager{}
        } else {
            cfg.secretManager = sm
        }
    case "vault":
        addr := os.Getenv("VAULT_ADDR")
        token := os.Getenv("VAULT_TOKEN")
        pathPrefix := os.Getenv("VAULT_PATH_PREFIX")
        if addr == "" || token == "" {
            log.Warn().Msg("VAULT_ADDR or VAULT_TOKEN not set, falling back to env vars")
            cfg.secretManager = &NoOpSecretManager{}
            break
        }
        sm, err := NewVaultSecretManager(addr, token, pathPrefix)
        if err != nil {
            log.Error().Err(err).Msg("failed to init Vault secret manager, falling back to env vars")
            cfg.secretManager = &NoOpSecretManager{}
        } else {
            cfg.secretManager = sm
        }
    default:
        // Fallback to environment variables
        cfg.secretManager = &NoOpSecretManager{}
    }
    
    return cfg, nil
}

// Get retrieves config value, trying secret manager first, then env vars
func (c *Config) Get(key string) string {
    // Check cache first
    if val, ok := c.cache[key]; ok {
        return val
    }
    
    // Try secret manager for sensitive keys
    if isSensitiveKey(key) {
        if val, err := c.secretManager.GetSecret(context.Background(), key); err == nil {
            c.cache[key] = val
            return val
        }
    }
    
    // Fallback to environment variable
    val := os.Getenv(key)
    if val != "" {
        c.cache[key] = val
    }
    return val
}

func isSensitiveKey(key string) bool {
    sensitiveKeys := []string{
        "DB_PASSWORD",
        "JWT_SECRET",
        "REDIS_PASSWORD",
        "RABBITMQ_PASSWORD",
        "API_KEY",
    }
    for _, sk := range sensitiveKeys {
        if key == sk {
            return true
        }
    }
    return false
}
```

**Usage in main.go:**

```go
func main() {
    ctx := context.Background()
    
    // Initialize config dengan secret manager
    cfg, err := config.NewConfig(ctx)
    if err != nil {
        log.Fatal().Err(err).Msg("failed to load config")
    }
    defer func() {
        if sm, ok := cfg.SecretManager().(interface{ Close() error }); ok {
            sm.Close()
        }
    }()
    
    // Get config values (akan otomatis load dari secret manager jika sensitive)
    dbPassword := cfg.Get("DB_PASSWORD")
    jwtSecret := cfg.Get("JWT_SECRET")
    port := cfg.Get("PORT") // Non-sensitive, dari env var biasa
    
    // ...
}
```

**Environment Variables untuk Secret Manager:**

```bash
# Secret Manager Configuration
SECRET_MANAGER_TYPE=gcp  # gcp, vault, env

# GCP Secret Manager
GCP_PROJECT_ID=my-project-id
# Authentication via Application Default Credentials (ADC)
# atau GOOGLE_APPLICATION_CREDENTIALS=/path/to/service-account.json

# HashiCorp Vault
VAULT_ADDR=https://vault.example.com:8200
VAULT_TOKEN=your-vault-token
VAULT_PATH_PREFIX=secret/data/app  # KV v2 path

# Application Config (non-sensitive)
PORT=8080
ENV=production
DB_HOST=db.example.com
DB_PORT=5432
```

**Best Practices:**

1. **Cache Secrets**: Cache secrets di memory untuk menghindari frequent API calls
2. **Fallback Mechanism**: Selalu fallback ke env vars jika secret manager unavailable
3. **Error Handling**: Log errors tapi jangan fail startup jika secret manager unavailable (untuk development)
4. **Secret Rotation**: Handle secret rotation dengan TTL atau versioning
5. **Local Development**: Gunakan env vars atau .env file, tidak perlu secret manager
6. **Health Check**: Monitor secret manager connectivity

## 11. Tenant Context Best Practices

### 11.1 Context Management

**Dos:**
- ✅ Selalu extract tenant context dari context, jangan hardcode
- ✅ Validasi tenant context sebelum query ke tenant database
- ✅ Log tenant ID di semua operations untuk traceability
- ✅ Handle tenant context errors dengan proper HTTP status codes

**Don'ts:**
- ❌ Jangan assume tenant context selalu ada (validasi dulu)
- ❌ Jangan query tenant database tanpa tenant context
- ❌ Jangan leak tenant data ke response yang tidak authorized
- ❌ Jangan cache tenant data terlalu lama (bisa stale)

### 11.2 Database Connection Management

**Connection Pool Strategy:**
```go
// Best practice: Cache connection pools per tenant
// But cleanup unused connections periodically
type DBManager struct {
    tenantPools map[string]*pgxpool.Pool
    lastUsed    map[string]time.Time
    mu          sync.RWMutex
    cleanupTick *time.Ticker
}

// Periodic cleanup untuk connections yang tidak digunakan
func (dm *DBManager) cleanupUnusedConnections() {
    dm.mu.Lock()
    defer dm.mu.Unlock()
    
    cutoff := time.Now().Add(-30 * time.Minute)
    for dbName, lastUsed := range dm.lastUsed {
        if lastUsed.Before(cutoff) {
            if pool, ok := dm.tenantPools[dbName]; ok {
                pool.Close()
                delete(dm.tenantPools, dbName)
                delete(dm.lastUsed, dbName)
                log.Info().Str("database", dbName).Msg("closed unused tenant connection")
            }
        }
    }
}
```

### 11.3 Testing Tenant Context

**Unit Test Example:**
```go
func TestTenantMiddleware(t *testing.T) {
    tests := []struct {
        name           string
        headerValue    string
        wantStatusCode int
    }{
        {
            name:           "valid tenant ID",
            headerValue:    "550e8400-e29b-41d4-a716-446655440000",
            wantStatusCode: http.StatusOK,
        },
        {
            name:           "missing header",
            headerValue:    "",
            wantStatusCode: http.StatusBadRequest,
        },
        {
            name:           "invalid UUID format",
            headerValue:    "invalid-uuid",
            wantStatusCode: http.StatusBadRequest,
        },
        {
            name:           "non-existent tenant",
            headerValue:    "00000000-0000-0000-0000-000000000000",
            wantStatusCode: http.StatusNotFound,
        },
    }
    
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            // Setup test
            // ... (mock corporate repository, db manager)
            
            req := httptest.NewRequest("GET", "/api/v1/employees", nil)
            if tt.headerValue != "" {
                req.Header.Set("X-Tenant-Id", tt.headerValue)
            }
            
            w := httptest.NewRecorder()
            handler := middleware.Tenant(mockRepo, mockDBManager)(nextHandler)
            handler.ServeHTTP(w, req)
            
            assert.Equal(t, tt.wantStatusCode, w.Code)
        })
    }
}
```

### 11.4 Security Considerations

**Tenant Isolation:**
- ✅ Validasi tenant ID di setiap request
- ✅ Jangan allow cross-tenant data access
- ✅ Audit log semua tenant context switches
- ✅ Rate limiting per tenant

**Example:**
```go
// Validasi user memiliki akses ke tenant yang diminta
func validateUserTenantAccess(ctx context.Context, userID uuid.UUID, tenantID uuid.UUID) error {
    // Query dari landlord DB: check user-tenant relationship
    hasAccess, err := userRepo.HasTenantAccess(ctx, userID, tenantID)
    if err != nil {
        return err
    }
    if !hasAccess {
        return errors.New("user does not have access to this tenant")
    }
    return nil
}
```

## 12. Resilience Patterns

### 12.1 Circuit Breaker Pattern

**Tujuan:** Mencegah cascade failure ketika tenant database atau external service tidak available.

**States:**
- **Closed**: Normal operation, requests diproses
- **Open**: Circuit terbuka, requests langsung fail tanpa mencoba
- **Half-Open**: Testing state, beberapa requests diizinkan untuk test recovery

**Implementation:**

```go
// internal/infrastructure/resilience/circuit_breaker.go
package resilience

import (
    "errors"
    "sync"
    "time"
)

var (
    ErrCircuitOpen = errors.New("circuit breaker is open")
)

type CircuitState int

const (
    StateClosed CircuitState = iota
    StateOpen
    StateHalfOpen
)

type CircuitBreakerConfig struct {
    FailureThreshold   int           // Jumlah failure sebelum open (default: 5)
    SuccessThreshold   int           // Jumlah success di half-open sebelum close (default: 2)
    Timeout            time.Duration // Waktu tunggu sebelum half-open (default: 30s)
    MaxHalfOpenRequests int          // Max requests di half-open state (default: 3)
}

func DefaultCircuitBreakerConfig() CircuitBreakerConfig {
    return CircuitBreakerConfig{
        FailureThreshold:    5,
        SuccessThreshold:    2,
        Timeout:             30 * time.Second,
        MaxHalfOpenRequests: 3,
    }
}

type CircuitBreaker struct {
    config          CircuitBreakerConfig
    state           CircuitState
    failureCount    int
    successCount    int
    lastFailureTime time.Time
    halfOpenCount   int
    mu              sync.RWMutex
}

func NewCircuitBreaker(config CircuitBreakerConfig) *CircuitBreaker {
    return &CircuitBreaker{
        config: config,
        state:  StateClosed,
    }
}

// CanExecute checks if request can be executed
func (cb *CircuitBreaker) CanExecute() error {
    cb.mu.Lock()
    defer cb.mu.Unlock()

    switch cb.state {
    case StateClosed:
        return nil
    case StateOpen:
        // Check if timeout has passed
        if time.Since(cb.lastFailureTime) > cb.config.Timeout {
            cb.state = StateHalfOpen
            cb.halfOpenCount = 0
            cb.successCount = 0
            return nil
        }
        return ErrCircuitOpen
    case StateHalfOpen:
        if cb.halfOpenCount >= cb.config.MaxHalfOpenRequests {
            return ErrCircuitOpen
        }
        cb.halfOpenCount++
        return nil
    }
    return nil
}

// RecordSuccess records successful execution
func (cb *CircuitBreaker) RecordSuccess() {
    cb.mu.Lock()
    defer cb.mu.Unlock()

    switch cb.state {
    case StateClosed:
        cb.failureCount = 0 // Reset failure count
    case StateHalfOpen:
        cb.successCount++
        if cb.successCount >= cb.config.SuccessThreshold {
            cb.state = StateClosed
            cb.failureCount = 0
            cb.successCount = 0
        }
    }
}

// RecordFailure records failed execution
func (cb *CircuitBreaker) RecordFailure() {
    cb.mu.Lock()
    defer cb.mu.Unlock()

    cb.lastFailureTime = time.Now()

    switch cb.state {
    case StateClosed:
        cb.failureCount++
        if cb.failureCount >= cb.config.FailureThreshold {
            cb.state = StateOpen
        }
    case StateHalfOpen:
        cb.state = StateOpen
        cb.failureCount = cb.config.FailureThreshold
    }
}

// GetState returns current circuit state
func (cb *CircuitBreaker) GetState() CircuitState {
    cb.mu.RLock()
    defer cb.mu.RUnlock()
    return cb.state
}

// Execute wraps function execution with circuit breaker
func (cb *CircuitBreaker) Execute(fn func() error) error {
    if err := cb.CanExecute(); err != nil {
        return err
    }

    err := fn()
    if err != nil {
        cb.RecordFailure()
        return err
    }

    cb.RecordSuccess()
    return nil
}
```

**Integration dengan DBManager:**

```go
// internal/infrastructure/persistence/db_manager.go (updated)
type DBManager struct {
    landlordPool     *pgxpool.Pool
    tenantPools      map[string]*pgxpool.Pool
    circuitBreakers  map[string]*resilience.CircuitBreaker // Per-tenant circuit breaker
    mu               sync.RWMutex
    config           *DBConfig
    lastUsed         map[string]time.Time
}

func (dm *DBManager) GetTenantPoolWithCircuitBreaker(ctx context.Context, databaseName string) (*pgxpool.Pool, error) {
    // Check circuit breaker first
    dm.mu.RLock()
    cb, exists := dm.circuitBreakers[databaseName]
    dm.mu.RUnlock()

    if exists {
        if err := cb.CanExecute(); err != nil {
            return nil, fmt.Errorf("tenant database %s circuit breaker open: %w", databaseName, err)
        }
    }

    pool, err := dm.GetTenantPool(ctx, databaseName)
    if err != nil {
        if cb != nil {
            cb.RecordFailure()
        }
        return nil, err
    }

    // Verify connection is healthy
    if err := pool.Ping(ctx); err != nil {
        if cb != nil {
            cb.RecordFailure()
        }
        return nil, fmt.Errorf("tenant database %s ping failed: %w", databaseName, err)
    }

    if cb != nil {
        cb.RecordSuccess()
    }

    return pool, nil
}

// InitCircuitBreaker initializes circuit breaker for a tenant
func (dm *DBManager) InitCircuitBreaker(databaseName string) {
    dm.mu.Lock()
    defer dm.mu.Unlock()

    if dm.circuitBreakers == nil {
        dm.circuitBreakers = make(map[string]*resilience.CircuitBreaker)
    }

    if _, exists := dm.circuitBreakers[databaseName]; !exists {
        dm.circuitBreakers[databaseName] = resilience.NewCircuitBreaker(
            resilience.DefaultCircuitBreakerConfig(),
        )
    }
}
```

**Circuit Breaker Metrics:**

```go
// GetCircuitBreakerStats returns circuit breaker status for all tenants
func (dm *DBManager) GetCircuitBreakerStats() map[string]string {
    dm.mu.RLock()
    defer dm.mu.RUnlock()

    stats := make(map[string]string)
    for dbName, cb := range dm.circuitBreakers {
        state := cb.GetState()
        switch state {
        case resilience.StateClosed:
            stats[dbName] = "closed"
        case resilience.StateOpen:
            stats[dbName] = "open"
        case resilience.StateHalfOpen:
            stats[dbName] = "half-open"
        }
    }
    return stats
}
```

### 12.2 Rate Limiting

**Tujuan:** Mencegah abuse dan memastikan fair usage antar tenants dan users.

### ✅ SOLUSI OPTIMAL: Hybrid Rate Limiting (RECOMMENDED)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    HYBRID RATE LIMITING                                  │
│                    (Per-Tenant + Per-User)                              │
│                                                                          │
│   Skenario:                                                              │
│   - Tenant A: 5,000 users (assessment aktif) → butuh 3,000 req/s       │
│   - Tenant B: 10 users (normal)              → butuh 10 req/s          │
│   - Tenant C: 50 users (normal)              → butuh 50 req/s          │
│                                                                          │
│   ┌─────────────────────────────────────────────────────────────────┐   │
│   │  LAYER 1: Per-Tenant Rate Limit (DYNAMIC based on tier/mode)   │   │
│   │                                                                  │   │
│   │  Tenant A (assessment mode): 5,000 req/s  ← HIGH limit          │   │
│   │  Tenant B (normal mode):       500 req/s  ← Standard limit      │   │
│   │  Tenant C (normal mode):       500 req/s  ← Standard limit      │   │
│   │                                                                  │   │
│   │  → Isolasi antar tenant (Tenant A tidak ganggu B/C)            │   │
│   │  → Limit disesuaikan dengan subscription tier atau mode         │   │
│   └─────────────────────────────────────────────────────────────────┘   │
│                              │                                           │
│                              ▼                                           │
│   ┌─────────────────────────────────────────────────────────────────┐   │
│   │  LAYER 2: Per-User Rate Limit (sama untuk semua)               │   │
│   │                                                                  │   │
│   │  Semua users: 20 req/s per user                                 │   │
│   │                                                                  │   │
│   │  → Proteksi dari individual abuse/bot                          │   │
│   │  → Fair distribution dalam satu tenant                         │   │
│   │  → Mencegah satu user monopoli quota tenant                    │   │
│   └─────────────────────────────────────────────────────────────────┘   │
│                                                                          │
│   Contoh flow:                                                           │
│   1. Request masuk dari User X di Tenant A                              │
│   2. Check Layer 1: Tenant A masih punya quota? (5000 req/s) ✓         │
│   3. Check Layer 2: User X masih punya quota? (20 req/s) ✓             │
│   4. Request diteruskan                                                 │
│                                                                          │
│   Jika Tenant A sudah habis quota (5000 req/s):                         │
│   → Semua users di Tenant A di-block (429)                              │
│   → Tenant B dan C tidak terpengaruh ✓                                  │
│                                                                          │
│   Jika User X sudah habis quota (20 req/s) tapi Tenant A masih ada:    │
│   → Hanya User X yang di-block                                          │
│   → User lain di Tenant A masih bisa request ✓                         │
└─────────────────────────────────────────────────────────────────────────┘
```

### Tenant Tier Configuration

| Tier | Tenant Limit | Use Case |
|------|--------------|----------|
| **Free** | 100 req/s | Trial, small teams |
| **Standard** | 500 req/s | Normal operation |
| **Assessment** | 5,000 req/s | Active assessment (temporary) |
| **Enterprise** | 10,000 req/s | Large-scale operations |

### Dynamic Tenant Limit (Assessment Mode)

```go
// Tenant bisa request "assessment mode" sebelum assessment
// API: POST /api/v1/tenant/assessment-mode
// Body: { "expected_users": 5000, "duration_hours": 3 }
//
// System akan:
// 1. Increase tenant rate limit (5000 req/s)
// 2. Auto-revert setelah duration habis
// 3. Notify jika approaching limit
```

**Configuration:**

```go
// internal/infrastructure/resilience/rate_limiter.go
package resilience

import (
    "sync"
    "time"
)

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// HYBRID RATE LIMITER (RECOMMENDED)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

// HybridRateLimiterConfig combines per-tenant and per-user limiting
type HybridRateLimiterConfig struct {
    // Per-Tenant limits (Layer 1)
    TenantLimits map[string]int  // tenant_id -> req/s (dynamic per tier)
    DefaultTenantLimit int       // Default jika tenant tidak ada di map

    // Per-User limits (Layer 2)
    UserRequestsPerSecond int    // Max req/s per user
    UserBurstSize         int    // Max burst per user

    CleanupInterval time.Duration
}

func DefaultHybridConfig() HybridRateLimiterConfig {
    return HybridRateLimiterConfig{
        // Layer 1: Per-Tenant (default standard tier)
        TenantLimits:       make(map[string]int),
        DefaultTenantLimit: 500,  // 500 req/s untuk tenant standard

        // Layer 2: Per-User
        UserRequestsPerSecond: 20,  // 20 req/s per user
        UserBurstSize:         50,  // Burst up to 50

        CleanupInterval: 5 * time.Minute,
    }
}

// TenantTier defines rate limit tiers
type TenantTier string

const (
    TierFree       TenantTier = "free"
    TierStandard   TenantTier = "standard"
    TierAssessment TenantTier = "assessment"
    TierEnterprise TenantTier = "enterprise"
)

func GetTenantLimit(tier TenantTier) int {
    switch tier {
    case TierFree:
        return 100       // 100 req/s
    case TierStandard:
        return 500       // 500 req/s
    case TierAssessment:
        return 5000      // 5000 req/s (temporary untuk assessment)
    case TierEnterprise:
        return 10000     // 10000 req/s
    default:
        return 500
    }
}

// HybridRateLimiter implements two-layer rate limiting
type HybridRateLimiter struct {
    config        HybridRateLimiterConfig
    tenantBuckets map[string]*TokenBucket  // tenant_id -> bucket
    userBuckets   map[string]*TokenBucket  // user_id -> bucket
    tenantLimits  map[string]int           // tenant_id -> current limit (dynamic)
    mu            sync.RWMutex
}

func NewHybridRateLimiter(config HybridRateLimiterConfig) *HybridRateLimiter {
    rl := &HybridRateLimiter{
        config:        config,
        tenantBuckets: make(map[string]*TokenBucket),
        userBuckets:   make(map[string]*TokenBucket),
        tenantLimits:  make(map[string]int),
    }
    go rl.cleanup()
    return rl
}

// Allow checks both tenant and user limits
// Returns: (allowed bool, blockedBy string)
// blockedBy: "tenant", "user", or "" if allowed
func (rl *HybridRateLimiter) Allow(tenantID, userID string) (bool, string) {
    rl.mu.Lock()
    defer rl.mu.Unlock()

    // Layer 1: Check tenant limit
    tenantLimit := rl.getTenantLimit(tenantID)
    tenantBucket, exists := rl.tenantBuckets[tenantID]
    if !exists {
        tenantBucket = NewTokenBucket(tenantLimit*2, tenantLimit) // burst = 2x limit
        rl.tenantBuckets[tenantID] = tenantBucket
    }

    if !tenantBucket.Allow() {
        return false, "tenant" // Blocked by tenant limit
    }

    // Layer 2: Check user limit
    userBucket, exists := rl.userBuckets[userID]
    if !exists {
        userBucket = NewTokenBucket(
            rl.config.UserBurstSize,
            rl.config.UserRequestsPerSecond,
        )
        rl.userBuckets[userID] = userBucket
    }

    if !userBucket.Allow() {
        // Refund tenant token karena user blocked
        tenantBucket.Refund()
        return false, "user" // Blocked by user limit
    }

    return true, "" // Allowed
}

// SetTenantLimit dynamically updates tenant limit (e.g., for assessment mode)
func (rl *HybridRateLimiter) SetTenantLimit(tenantID string, limit int) {
    rl.mu.Lock()
    defer rl.mu.Unlock()

    rl.tenantLimits[tenantID] = limit

    // Recreate bucket with new limit
    rl.tenantBuckets[tenantID] = NewTokenBucket(limit*2, limit)
}

// EnableAssessmentMode sets high limit for assessment
func (rl *HybridRateLimiter) EnableAssessmentMode(tenantID string, expectedUsers int) {
    // Calculate limit: expectedUsers * 2 req/s per user (buffer)
    limit := expectedUsers * 2
    if limit < 1000 {
        limit = 1000 // Minimum 1000 req/s
    }
    if limit > 10000 {
        limit = 10000 // Maximum 10000 req/s
    }
    rl.SetTenantLimit(tenantID, limit)
}

// DisableAssessmentMode reverts to standard limit
func (rl *HybridRateLimiter) DisableAssessmentMode(tenantID string) {
    rl.SetTenantLimit(tenantID, GetTenantLimit(TierStandard))
}

func (rl *HybridRateLimiter) getTenantLimit(tenantID string) int {
    if limit, ok := rl.tenantLimits[tenantID]; ok {
        return limit
    }
    if limit, ok := rl.config.TenantLimits[tenantID]; ok {
        return limit
    }
    return rl.config.DefaultTenantLimit
}

func (rl *HybridRateLimiter) cleanup() {
    ticker := time.NewTicker(rl.config.CleanupInterval)
    for range ticker.C {
        rl.mu.Lock()
        // Cleanup inactive buckets (implementation)
        rl.mu.Unlock()
    }
}

// GetStats returns rate limiter statistics
func (rl *HybridRateLimiter) GetStats() map[string]interface{} {
    rl.mu.RLock()
    defer rl.mu.RUnlock()

    return map[string]interface{}{
        "active_tenants": len(rl.tenantBuckets),
        "active_users":   len(rl.userBuckets),
        "tenant_limits":  rl.tenantLimits,
    }
}

// Refund adds back a token (used when request blocked at later layer)
func (tb *TokenBucket) Refund() {
    tb.mu.Lock()
    defer tb.mu.Unlock()
    if tb.tokens < tb.capacity {
        tb.tokens++
    }
}

// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
// LEGACY CONFIGS (untuk backward compatibility)
// ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

type RateLimiterConfig struct {
    RequestsPerSecond int
    BurstSize         int
    CleanupInterval   time.Duration
}

func DefaultRateLimiterConfig() RateLimiterConfig {
    return RateLimiterConfig{
        RequestsPerSecond: 100,
        BurstSize:         200,
        CleanupInterval:   5 * time.Minute,
    }
}

type PerUserRateLimiterConfig struct {
    RequestsPerSecond int
    BurstSize         int
    CleanupInterval   time.Duration
}

func DefaultPerUserRateLimiterConfig() PerUserRateLimiterConfig {
    return PerUserRateLimiterConfig{
        RequestsPerSecond: 20,
        BurstSize:         50,
        CleanupInterval:   5 * time.Minute,
    }
}
```

**Hybrid Rate Limiter Middleware:**

```go
// internal/presentation/http/middleware/rate_limit.go
package middleware

import (
    "fmt"
    "net/http"
    "go-multitenant/internal/infrastructure/resilience"
)

// HybridRateLimitMiddleware applies two-layer rate limiting
func HybridRateLimitMiddleware(limiter *resilience.HybridRateLimiter) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            // Skip health checks
            if r.URL.Path == "/health" || r.URL.Path == "/health/ready" {
                next.ServeHTTP(w, r)
                return
            }

            // Get tenant and user from context
            tenantCtx, hasTenant := GetTenantContext(r.Context())
            userID := getUserIDFromContext(r.Context())

            // If no tenant context, skip rate limiting (akan di-handle auth middleware)
            if !hasTenant {
                next.ServeHTTP(w, r)
                return
            }

            tenantID := tenantCtx.CorporateID.String()

            // Check hybrid rate limit
            allowed, blockedBy := limiter.Allow(tenantID, userID)

            if !allowed {
                w.Header().Set("Retry-After", "1")

                switch blockedBy {
                case "tenant":
                    // Tenant limit exceeded
                    w.Header().Set("X-RateLimit-Scope", "tenant")
                    w.Header().Set("X-RateLimit-Tenant-ID", tenantID)
                    http.Error(w,
                        fmt.Sprintf("tenant rate limit exceeded (tenant: %s)", tenantID),
                        http.StatusTooManyRequests,
                    )
                case "user":
                    // User limit exceeded
                    w.Header().Set("X-RateLimit-Scope", "user")
                    w.Header().Set("X-RateLimit-User-ID", userID)
                    http.Error(w,
                        "user rate limit exceeded",
                        http.StatusTooManyRequests,
                    )
                }
                return
            }

            next.ServeHTTP(w, r)
        })
    }
}
```

**Assessment Mode API:**

```go
// internal/presentation/http/handlers/tenant.go

// EnableAssessmentMode enables high rate limit for assessment
// POST /api/v1/tenant/assessment-mode
func (h *TenantHandler) EnableAssessmentMode(w http.ResponseWriter, r *http.Request) {
    var req struct {
        ExpectedUsers  int `json:"expected_users"`
        DurationHours  int `json:"duration_hours"`
    }

    if err := json.NewDecoder(r.Body).Decode(&req); err != nil {
        http.Error(w, "invalid request body", http.StatusBadRequest)
        return
    }

    // Validation
    if req.ExpectedUsers < 100 || req.ExpectedUsers > 100000 {
        http.Error(w, "expected_users must be between 100 and 100000", http.StatusBadRequest)
        return
    }
    if req.DurationHours < 1 || req.DurationHours > 24 {
        http.Error(w, "duration_hours must be between 1 and 24", http.StatusBadRequest)
        return
    }

    tenantCtx, _ := middleware.GetTenantContext(r.Context())
    tenantID := tenantCtx.CorporateID.String()

    // Enable assessment mode
    h.rateLimiter.EnableAssessmentMode(tenantID, req.ExpectedUsers)

    // Schedule auto-disable
    go func() {
        time.Sleep(time.Duration(req.DurationHours) * time.Hour)
        h.rateLimiter.DisableAssessmentMode(tenantID)
        log.Info().
            Str("tenant_id", tenantID).
            Msg("assessment mode auto-disabled")
    }()

    // Log
    log.Info().
        Str("tenant_id", tenantID).
        Int("expected_users", req.ExpectedUsers).
        Int("duration_hours", req.DurationHours).
        Msg("assessment mode enabled")

    w.WriteHeader(http.StatusOK)
    json.NewEncoder(w).Encode(map[string]interface{}{
        "status":         "assessment_mode_enabled",
        "tenant_id":      tenantID,
        "rate_limit":     req.ExpectedUsers * 2,
        "expires_in":     fmt.Sprintf("%dh", req.DurationHours),
    })
}

// DisableAssessmentMode reverts to standard rate limit
// DELETE /api/v1/tenant/assessment-mode
func (h *TenantHandler) DisableAssessmentMode(w http.ResponseWriter, r *http.Request) {
    tenantCtx, _ := middleware.GetTenantContext(r.Context())
    tenantID := tenantCtx.CorporateID.String()

    h.rateLimiter.DisableAssessmentMode(tenantID)

    log.Info().
        Str("tenant_id", tenantID).
        Msg("assessment mode disabled")

    w.WriteHeader(http.StatusOK)
    json.NewEncoder(w).Encode(map[string]interface{}{
        "status":     "assessment_mode_disabled",
        "tenant_id":  tenantID,
        "rate_limit": resilience.GetTenantLimit(resilience.TierStandard),
    })
}
```

**Environment Variables:**

```bash
# Hybrid Rate Limiting Configuration
RATE_LIMIT_MODE=hybrid                    # hybrid | per_tenant | per_user

# Per-Tenant defaults (Layer 1)
RATE_LIMIT_TENANT_DEFAULT=500             # Default limit untuk tenant
RATE_LIMIT_TENANT_FREE=100                # Limit untuk free tier
RATE_LIMIT_TENANT_STANDARD=500            # Limit untuk standard tier
RATE_LIMIT_TENANT_ENTERPRISE=10000        # Limit untuk enterprise tier

# Per-User (Layer 2)
RATE_LIMIT_USER_REQUESTS_PER_SECOND=20    # Per user
RATE_LIMIT_USER_BURST_SIZE=50             # Per user burst
```

### Token Bucket: Refill Mechanism (Kapan Reset?)

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    TOKEN BUCKET - CONTINUOUS REFILL                      │
│                    (BUKAN reset per interval!)                          │
│                                                                          │
│   ════════════════════════════════════════════════════════════════════  │
│   KEY CONCEPT: Token refill CONTINUOUS, bukan per-detik/per-menit      │
│   ════════════════════════════════════════════════════════════════════  │
│                                                                          │
│   Config Example: 20 req/s, burst 50                                    │
│                                                                          │
│   Timeline:                                                              │
│   ─────────────────────────────────────────────────────────────────     │
│   t=0.00s  │██████████████████████████████████████████████████│ 50 tok │
│            │ User burst 50 requests                           │         │
│   t=0.00s  │                                                  │ 0 tok  │
│            │ Request ke-51 → 429 BLOCKED                      │         │
│            │                                                  │         │
│   t=0.05s  │█                                                 │ 1 tok  │
│            │ +1 token (0.05s × 20/s = 1 token)               │         │
│            │ Request → OK                                     │         │
│            │                                                  │         │
│   t=0.10s  │█                                                 │ 1 tok  │
│            │ +1 token (0.05s × 20/s = 1 token)               │         │
│            │ Request → OK                                     │         │
│            │                                                  │         │
│   t=1.00s  │████████████████████                              │ 20 tok │
│            │ +20 tokens (1s × 20/s)                          │         │
│            │                                                  │         │
│   t=2.50s  │██████████████████████████████████████████████████│ 50 tok │
│            │ Full capacity reached (capped)                   │         │
│   ─────────────────────────────────────────────────────────────────     │
│                                                                          │
│   ════════════════════════════════════════════════════════════════════  │
│   RECOVERY TIME:                                                         │
│   ════════════════════════════════════════════════════════════════════  │
│                                                                          │
│   Per-User (20 req/s, burst 50):                                        │
│   - 1 token recovery: 1 ÷ 20 = 50ms                                     │
│   - Full recovery (0→50): 50 ÷ 20 = 2.5 seconds                         │
│                                                                          │
│   Per-Tenant Assessment (5000 req/s, burst 10000):                      │
│   - 1 token recovery: 1 ÷ 5000 = 0.2ms                                  │
│   - Full recovery (0→10000): 10000 ÷ 5000 = 2 seconds                   │
│                                                                          │
│   Per-Tenant Standard (500 req/s, burst 1000):                          │
│   - 1 token recovery: 1 ÷ 500 = 2ms                                     │
│   - Full recovery (0→1000): 1000 ÷ 500 = 2 seconds                      │
│                                                                          │
│   ════════════════════════════════════════════════════════════════════  │
│   IMPORTANT:                                                             │
│   - Refill dihitung SAAT REQUEST MASUK (lazy evaluation)                │
│   - Tidak ada background timer yang terus-menerus refill                │
│   - Lebih efisien memory dan CPU                                        │
│   ════════════════════════════════════════════════════════════════════  │
└─────────────────────────────────────────────────────────────────────────┘
```

**Implementation:**

```go
type TokenBucket struct {
    tokens     float64
    capacity   float64
    refillRate float64   // tokens per second (e.g., 20 = 20 req/s)
    lastRefill time.Time // waktu terakhir refill dihitung
    mu         sync.Mutex
}

func NewTokenBucket(capacity int, refillRate int) *TokenBucket {
    return &TokenBucket{
        tokens:     float64(capacity),  // Start dengan full capacity
        capacity:   float64(capacity),  // Maximum tokens (burst limit)
        refillRate: float64(refillRate), // Tokens added per second
        lastRefill: time.Now(),
    }
}

func (tb *TokenBucket) Allow() bool {
    tb.mu.Lock()
    defer tb.mu.Unlock()

    // ═══════════════════════════════════════════════════════════════
    // STEP 1: Refill tokens berdasarkan waktu yang berlalu
    // ═══════════════════════════════════════════════════════════════
    now := time.Now()
    elapsed := now.Sub(tb.lastRefill).Seconds()

    // Tambahkan tokens: elapsed_time × refill_rate
    // Contoh: 0.1 detik × 20/s = 2 tokens
    tb.tokens += elapsed * tb.refillRate

    // Cap at capacity (tidak boleh melebihi burst limit)
    if tb.tokens > tb.capacity {
        tb.tokens = tb.capacity
    }

    tb.lastRefill = now

    // ═══════════════════════════════════════════════════════════════
    // STEP 2: Check apakah ada token tersedia
    // ═══════════════════════════════════════════════════════════════
    if tb.tokens >= 1 {
        tb.tokens--  // Consume 1 token
        return true  // Request allowed
    }

    return false  // No tokens available → 429 Too Many Requests
}

// GetAvailableTokens returns current available tokens (for monitoring)
func (tb *TokenBucket) GetAvailableTokens() float64 {
    tb.mu.Lock()
    defer tb.mu.Unlock()

    // Calculate current tokens (with refill)
    elapsed := time.Since(tb.lastRefill).Seconds()
    tokens := tb.tokens + (elapsed * tb.refillRate)
    if tokens > tb.capacity {
        tokens = tb.capacity
    }
    return tokens
}

// GetRecoveryTime returns time until N tokens available
func (tb *TokenBucket) GetRecoveryTime(tokensNeeded float64) time.Duration {
    tb.mu.Lock()
    defer tb.mu.Unlock()

    currentTokens := tb.tokens
    if currentTokens >= tokensNeeded {
        return 0
    }

    tokensToRecover := tokensNeeded - currentTokens
    secondsNeeded := tokensToRecover / tb.refillRate
    return time.Duration(secondsNeeded * float64(time.Second))
}
```

**Response Headers untuk Client:**

```go
// Middleware menambahkan headers untuk inform client tentang rate limit
func (rl *HybridRateLimiter) AddRateLimitHeaders(w http.ResponseWriter, tenantID, userID string) {
    // Tenant info
    tenantBucket := rl.getTenantBucket(tenantID)
    w.Header().Set("X-RateLimit-Tenant-Limit", fmt.Sprintf("%d", rl.getTenantLimit(tenantID)))
    w.Header().Set("X-RateLimit-Tenant-Remaining", fmt.Sprintf("%.0f", tenantBucket.GetAvailableTokens()))

    // User info
    userBucket := rl.getUserBucket(userID)
    w.Header().Set("X-RateLimit-User-Limit", fmt.Sprintf("%d", rl.config.UserRequestsPerSecond))
    w.Header().Set("X-RateLimit-User-Remaining", fmt.Sprintf("%.0f", userBucket.GetAvailableTokens()))

    // Recovery time jika blocked
    if userBucket.GetAvailableTokens() < 1 {
        recovery := userBucket.GetRecoveryTime(1)
        w.Header().Set("Retry-After", fmt.Sprintf("%.2f", recovery.Seconds()))
    }
}
```

**Example Response Headers:**

```http
HTTP/1.1 200 OK
X-RateLimit-Tenant-Limit: 5000
X-RateLimit-Tenant-Remaining: 4532
X-RateLimit-User-Limit: 20
X-RateLimit-User-Remaining: 15

# Jika blocked:
HTTP/1.1 429 Too Many Requests
X-RateLimit-Scope: user
X-RateLimit-User-Limit: 20
X-RateLimit-User-Remaining: 0
Retry-After: 0.05
```

// RateLimiter manages rate limiters per tenant
type RateLimiter struct {
    config   RateLimiterConfig
    buckets  map[string]*TokenBucket // tenant ID -> bucket
    mu       sync.RWMutex
    lastUsed map[string]time.Time
}

func NewRateLimiter(config RateLimiterConfig) *RateLimiter {
    rl := &RateLimiter{
        config:   config,
        buckets:  make(map[string]*TokenBucket),
        lastUsed: make(map[string]time.Time),
    }

    // Start cleanup goroutine
    go rl.cleanup()

    return rl
}

func (rl *RateLimiter) Allow(tenantID string) bool {
    rl.mu.Lock()
    bucket, exists := rl.buckets[tenantID]
    if !exists {
        bucket = NewTokenBucket(rl.config.BurstSize, rl.config.RequestsPerSecond)
        rl.buckets[tenantID] = bucket
    }
    rl.lastUsed[tenantID] = time.Now()
    rl.mu.Unlock()

    return bucket.Allow()
}

func (rl *RateLimiter) cleanup() {
    ticker := time.NewTicker(rl.config.CleanupInterval)
    for range ticker.C {
        rl.mu.Lock()
        cutoff := time.Now().Add(-30 * time.Minute)
        for tenantID, lastUsed := range rl.lastUsed {
            if lastUsed.Before(cutoff) {
                delete(rl.buckets, tenantID)
                delete(rl.lastUsed, tenantID)
            }
        }
        rl.mu.Unlock()
    }
}

// GetStats returns rate limiter statistics
func (rl *RateLimiter) GetStats() map[string]interface{} {
    rl.mu.RLock()
    defer rl.mu.RUnlock()

    return map[string]interface{}{
        "active_tenants":       len(rl.buckets),
        "requests_per_second":  rl.config.RequestsPerSecond,
        "burst_size":           rl.config.BurstSize,
    }
}
```

**Rate Limiting Middleware:**

```go
// internal/presentation/http/middleware/rate_limit.go
package middleware

import (
    "net/http"
    "go-multitenant/internal/infrastructure/resilience"
)

func RateLimitMiddleware(limiter *resilience.RateLimiter) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            // Get tenant ID from context (set by TenantMiddleware)
            tenantCtx, ok := GetTenantContext(r.Context())
            if !ok {
                // No tenant context, skip rate limiting
                next.ServeHTTP(w, r)
                return
            }

            tenantID := tenantCtx.CorporateID.String()

            if !limiter.Allow(tenantID) {
                w.Header().Set("Retry-After", "1")
                w.Header().Set("X-RateLimit-Limit", fmt.Sprintf("%d", limiter.GetConfig().RequestsPerSecond))
                http.Error(w, "rate limit exceeded", http.StatusTooManyRequests)
                return
            }

            next.ServeHTTP(w, r)
        })
    }
}
```

**Environment Variables untuk Rate Limiting:**

```bash
# Rate Limiting Configuration
RATE_LIMIT_REQUESTS_PER_SECOND=100  # Per tenant
RATE_LIMIT_BURST_SIZE=200            # Max burst
RATE_LIMIT_ENABLED=true              # Enable/disable rate limiting
```

### 12.3 Enhanced Caching Strategy

**Tujuan:** Mengurangi database load dan meningkatkan response time.

**Cache Layers:**
1. **L1 Cache**: In-memory (sync.Map) - untuk hot data
2. **L2 Cache**: Redis (optional) - untuk distributed caching

**Entity-specific TTL:**

| Entity | TTL | Reason |
|--------|-----|--------|
| Corporate (tenant info) | 5 minutes | Frequently accessed, rarely changes |
| User basic info | 2 minutes | Moderate access, security-sensitive |
| Permissions | 1 minute | Security-critical, needs fresh data |
| Employee list | 30 seconds | Frequently changes |
| Static config | 1 hour | Rarely changes |

**Implementation:**

```go
// internal/infrastructure/cache/cache.go
package cache

import (
    "context"
    "encoding/json"
    "sync"
    "time"

    "github.com/rs/zerolog/log"
)

type CacheConfig struct {
    DefaultTTL       time.Duration
    CleanupInterval  time.Duration
    MaxEntries       int
}

func DefaultCacheConfig() CacheConfig {
    return CacheConfig{
        DefaultTTL:      5 * time.Minute,
        CleanupInterval: 1 * time.Minute,
        MaxEntries:      10000,
    }
}

type cacheEntry struct {
    value     interface{}
    expiresAt time.Time
}

// L1Cache is an in-memory cache
type L1Cache struct {
    config  CacheConfig
    entries sync.Map
    count   int64
    mu      sync.RWMutex
}

func NewL1Cache(config CacheConfig) *L1Cache {
    cache := &L1Cache{
        config: config,
    }

    // Start cleanup goroutine
    go cache.cleanup()

    return cache
}

func (c *L1Cache) Get(ctx context.Context, key string) (interface{}, bool) {
    entry, ok := c.entries.Load(key)
    if !ok {
        return nil, false
    }

    e := entry.(*cacheEntry)
    if time.Now().After(e.expiresAt) {
        c.entries.Delete(key)
        return nil, false
    }

    return e.value, true
}

func (c *L1Cache) Set(ctx context.Context, key string, value interface{}, ttl time.Duration) error {
    if ttl == 0 {
        ttl = c.config.DefaultTTL
    }

    c.entries.Store(key, &cacheEntry{
        value:     value,
        expiresAt: time.Now().Add(ttl),
    })

    return nil
}

func (c *L1Cache) Delete(ctx context.Context, key string) error {
    c.entries.Delete(key)
    return nil
}

func (c *L1Cache) cleanup() {
    ticker := time.NewTicker(c.config.CleanupInterval)
    for range ticker.C {
        now := time.Now()
        c.entries.Range(func(key, value interface{}) bool {
            entry := value.(*cacheEntry)
            if now.After(entry.expiresAt) {
                c.entries.Delete(key)
            }
            return true
        })
    }
}

// CorporateCache specifically for corporate/tenant lookups
type CorporateCache struct {
    l1Cache *L1Cache
    ttl     time.Duration
}

func NewCorporateCache(l1 *L1Cache) *CorporateCache {
    return &CorporateCache{
        l1Cache: l1,
        ttl:     5 * time.Minute, // Corporate data cached for 5 minutes
    }
}

func (c *CorporateCache) GetByID(ctx context.Context, id string) (interface{}, bool) {
    key := "corporate:" + id
    return c.l1Cache.Get(ctx, key)
}

func (c *CorporateCache) Set(ctx context.Context, id string, corporate interface{}) error {
    key := "corporate:" + id
    return c.l1Cache.Set(ctx, key, corporate, c.ttl)
}

func (c *CorporateCache) Invalidate(ctx context.Context, id string) error {
    key := "corporate:" + id
    return c.l1Cache.Delete(ctx, key)
}
```

**Cache Key Patterns:**

```go
// internal/infrastructure/cache/keys.go
package cache

import "fmt"

// Cache key patterns
const (
    KeyPrefixCorporate  = "corporate"
    KeyPrefixUser       = "user"
    KeyPrefixPermission = "permission"
    KeyPrefixEmployee   = "employee"
)

func CorporateKey(id string) string {
    return fmt.Sprintf("%s:%s", KeyPrefixCorporate, id)
}

func UserKey(id string) string {
    return fmt.Sprintf("%s:%s", KeyPrefixUser, id)
}

func PermissionKey(userID, tenantID string) string {
    return fmt.Sprintf("%s:%s:%s", KeyPrefixPermission, userID, tenantID)
}

func EmployeeListKey(tenantID string, page, limit int) string {
    return fmt.Sprintf("%s:list:%s:%d:%d", KeyPrefixEmployee, tenantID, page, limit)
}
```

**Cache Invalidation Strategy:**

```go
// internal/infrastructure/cache/invalidation.go
package cache

import (
    "context"
    "github.com/rs/zerolog/log"
)

type CacheInvalidator struct {
    l1Cache *L1Cache
    // l2Cache *RedisCache // Optional
}

func NewCacheInvalidator(l1 *L1Cache) *CacheInvalidator {
    return &CacheInvalidator{
        l1Cache: l1,
    }
}

// InvalidateCorporate invalidates corporate cache when corporate is updated
func (ci *CacheInvalidator) InvalidateCorporate(ctx context.Context, corporateID string) {
    key := CorporateKey(corporateID)
    if err := ci.l1Cache.Delete(ctx, key); err != nil {
        log.Error().Err(err).Str("key", key).Msg("failed to invalidate corporate cache")
    }
}

// InvalidateUserPermissions invalidates user permissions across all tenants
func (ci *CacheInvalidator) InvalidateUserPermissions(ctx context.Context, userID string) {
    // Pattern-based invalidation for user permissions
    // In production with Redis, use SCAN with pattern matching
    log.Info().Str("user_id", userID).Msg("invalidating user permission cache")
}

// InvalidateTenantEmployees invalidates employee list cache for a tenant
func (ci *CacheInvalidator) InvalidateTenantEmployees(ctx context.Context, tenantID string) {
    // Invalidate all employee list pages for this tenant
    log.Info().Str("tenant_id", tenantID).Msg("invalidating tenant employee cache")
}
```

### 12.4 Graceful Shutdown

**Tujuan:** Memastikan aplikasi shutdown dengan benar tanpa kehilangan data atau request yang sedang diproses.

**Configuration:**

```go
// internal/infrastructure/config/shutdown.go
package config

import "time"

type ShutdownConfig struct {
    // Timeout untuk menunggu in-flight requests selesai
    GracePeriod time.Duration

    // Timeout untuk menutup database connections
    DBShutdownTimeout time.Duration

    // Timeout untuk menutup cache connections
    CacheShutdownTimeout time.Duration

    // Maximum wait time untuk semua shutdown operations
    MaxShutdownTime time.Duration
}

func DefaultShutdownConfig() ShutdownConfig {
    return ShutdownConfig{
        GracePeriod:          30 * time.Second,  // Wait 30s for in-flight requests
        DBShutdownTimeout:    10 * time.Second,  // Wait 10s for DB connections to close
        CacheShutdownTimeout: 5 * time.Second,   // Wait 5s for cache connections
        MaxShutdownTime:      60 * time.Second,  // Max total shutdown time
    }
}
```

**Implementation:**

```go
// internal/infrastructure/server/server.go
package server

import (
    "context"
    "net/http"
    "os"
    "os/signal"
    "sync/atomic"
    "syscall"
    "time"

    "github.com/rs/zerolog/log"
    "go-multitenant/internal/infrastructure/config"
    "go-multitenant/internal/infrastructure/persistence"
)

type Server struct {
    httpServer     *http.Server
    dbManager      *persistence.DBManager
    shutdownConfig config.ShutdownConfig
    inFlight       int64 // Atomic counter for in-flight requests
    isShuttingDown int32 // Atomic flag for shutdown state
}

func NewServer(
    handler http.Handler,
    dbManager *persistence.DBManager,
    shutdownConfig config.ShutdownConfig,
) *Server {
    return &Server{
        httpServer: &http.Server{
            Addr:         ":8080",
            Handler:      handler,
            ReadTimeout:  15 * time.Second,
            WriteTimeout: 15 * time.Second,
            IdleTimeout:  60 * time.Second,
        },
        dbManager:      dbManager,
        shutdownConfig: shutdownConfig,
    }
}

// InFlightMiddleware tracks in-flight requests
func (s *Server) InFlightMiddleware(next http.Handler) http.Handler {
    return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
        // Check if shutting down
        if atomic.LoadInt32(&s.isShuttingDown) == 1 {
            w.Header().Set("Connection", "close")
            http.Error(w, "server is shutting down", http.StatusServiceUnavailable)
            return
        }

        atomic.AddInt64(&s.inFlight, 1)
        defer atomic.AddInt64(&s.inFlight, -1)

        next.ServeHTTP(w, r)
    })
}

// Start starts the server with graceful shutdown handling
func (s *Server) Start() error {
    // Channel untuk shutdown signals
    quit := make(chan os.Signal, 1)
    signal.Notify(quit, syscall.SIGINT, syscall.SIGTERM)

    // Channel untuk server errors
    serverErr := make(chan error, 1)

    // Start server in goroutine
    go func() {
        log.Info().Str("addr", s.httpServer.Addr).Msg("starting HTTP server")
        if err := s.httpServer.ListenAndServe(); err != nil && err != http.ErrServerClosed {
            serverErr <- err
        }
    }()

    // Wait for shutdown signal or server error
    select {
    case err := <-serverErr:
        return err
    case sig := <-quit:
        log.Info().Str("signal", sig.String()).Msg("received shutdown signal")
        return s.Shutdown()
    }
}

// Shutdown performs graceful shutdown
func (s *Server) Shutdown() error {
    // Set shutdown flag
    atomic.StoreInt32(&s.isShuttingDown, 1)

    log.Info().Msg("starting graceful shutdown")

    // Create context with max timeout
    ctx, cancel := context.WithTimeout(context.Background(), s.shutdownConfig.MaxShutdownTime)
    defer cancel()

    // 1. Stop accepting new requests
    log.Info().Msg("stopping HTTP server from accepting new connections")

    // 2. Wait for in-flight requests (with timeout)
    log.Info().Msg("waiting for in-flight requests to complete")
    waitCtx, waitCancel := context.WithTimeout(ctx, s.shutdownConfig.GracePeriod)
    defer waitCancel()

    ticker := time.NewTicker(100 * time.Millisecond)
    defer ticker.Stop()

    for {
        select {
        case <-waitCtx.Done():
            inFlight := atomic.LoadInt64(&s.inFlight)
            if inFlight > 0 {
                log.Warn().Int64("in_flight", inFlight).Msg("grace period expired with in-flight requests")
            }
            goto shutdownHTTP
        case <-ticker.C:
            if atomic.LoadInt64(&s.inFlight) == 0 {
                log.Info().Msg("all in-flight requests completed")
                goto shutdownHTTP
            }
        }
    }

shutdownHTTP:
    // 3. Shutdown HTTP server
    log.Info().Msg("shutting down HTTP server")
    if err := s.httpServer.Shutdown(ctx); err != nil {
        log.Error().Err(err).Msg("HTTP server shutdown error")
    }

    // 4. Close database connections
    log.Info().Msg("closing database connections")
    dbCtx, dbCancel := context.WithTimeout(ctx, s.shutdownConfig.DBShutdownTimeout)
    defer dbCancel()

    done := make(chan struct{})
    go func() {
        s.dbManager.Close()
        close(done)
    }()

    select {
    case <-dbCtx.Done():
        log.Warn().Msg("database shutdown timeout")
    case <-done:
        log.Info().Msg("database connections closed")
    }

    log.Info().Msg("graceful shutdown completed")
    return nil
}

// GetInFlightCount returns current in-flight request count
func (s *Server) GetInFlightCount() int64 {
    return atomic.LoadInt64(&s.inFlight)
}

// IsShuttingDown returns true if server is shutting down
func (s *Server) IsShuttingDown() bool {
    return atomic.LoadInt32(&s.isShuttingDown) == 1
}
```

**Usage in main.go:**

```go
// cmd/api/main.go
func main() {
    ctx := context.Background()

    // Load config
    cfg, err := config.NewConfig(ctx)
    if err != nil {
        log.Fatal().Err(err).Msg("failed to load config")
    }

    // Initialize DB manager
    dbManager, err := persistence.NewDBManager(cfg.DB)
    if err != nil {
        log.Fatal().Err(err).Msg("failed to initialize database")
    }

    // Initialize router
    router := http.NewRouter(dbManager, /* other dependencies */)

    // Create server with graceful shutdown
    srv := server.NewServer(
        router,
        dbManager,
        config.DefaultShutdownConfig(),
    )

    // Wrap router with in-flight middleware
    wrappedRouter := srv.InFlightMiddleware(router)
    srv.SetHandler(wrappedRouter)

    // Start server (blocks until shutdown)
    if err := srv.Start(); err != nil {
        log.Fatal().Err(err).Msg("server error")
    }

    log.Info().Msg("server stopped")
}
```

**Environment Variables untuk Shutdown:**

```bash
# Graceful Shutdown Configuration
SHUTDOWN_GRACE_PERIOD=30s       # Wait for in-flight requests
SHUTDOWN_DB_TIMEOUT=10s         # DB connection close timeout
SHUTDOWN_CACHE_TIMEOUT=5s       # Cache connection close timeout
SHUTDOWN_MAX_TIME=60s           # Maximum total shutdown time
```

## 13. Monitoring & Observability

### 13.1 Health Check Endpoints

**Endpoint Types:**

| Endpoint | Purpose | Response |
|----------|---------|----------|
| `/health` | Basic liveness check | 200 OK if alive |
| `/health/ready` | Readiness check | 200 OK if ready to serve |
| `/health/live` | Liveness probe | 200 OK if not deadlocked |
| `/health/detailed` | Detailed health (internal) | Full component status |

**Implementation:**

```go
// internal/presentation/http/handlers/health.go
package handlers

import (
    "context"
    "encoding/json"
    "net/http"
    "time"

    "go-multitenant/internal/infrastructure/persistence"
)

type HealthHandler struct {
    dbManager *persistence.DBManager
    // cache     *cache.Cache
    // Add other dependencies
}

type HealthResponse struct {
    Status     string                 `json:"status"`
    Timestamp  time.Time              `json:"timestamp"`
    Components map[string]ComponentHealth `json:"components,omitempty"`
}

type ComponentHealth struct {
    Status  string `json:"status"`
    Latency string `json:"latency,omitempty"`
    Error   string `json:"error,omitempty"`
}

// BasicHealth - simple liveness check
func (h *HealthHandler) BasicHealth(w http.ResponseWriter, r *http.Request) {
    w.WriteHeader(http.StatusOK)
    json.NewEncoder(w).Encode(map[string]string{"status": "ok"})
}

// ReadinessCheck - checks if app is ready to serve traffic
func (h *HealthHandler) ReadinessCheck(w http.ResponseWriter, r *http.Request) {
    ctx, cancel := context.WithTimeout(r.Context(), 5*time.Second)
    defer cancel()

    // Check landlord database
    start := time.Now()
    if err := h.dbManager.GetLandlordPool().Ping(ctx); err != nil {
        w.WriteHeader(http.StatusServiceUnavailable)
        json.NewEncoder(w).Encode(HealthResponse{
            Status:    "unhealthy",
            Timestamp: time.Now(),
            Components: map[string]ComponentHealth{
                "landlord_db": {Status: "unhealthy", Error: err.Error()},
            },
        })
        return
    }
    dbLatency := time.Since(start)

    w.WriteHeader(http.StatusOK)
    json.NewEncoder(w).Encode(HealthResponse{
        Status:    "healthy",
        Timestamp: time.Now(),
        Components: map[string]ComponentHealth{
            "landlord_db": {Status: "healthy", Latency: dbLatency.String()},
        },
    })
}

// DetailedHealth - comprehensive health check (internal use only)
func (h *HealthHandler) DetailedHealth(w http.ResponseWriter, r *http.Request) {
    ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
    defer cancel()

    response := HealthResponse{
        Timestamp:  time.Now(),
        Components: make(map[string]ComponentHealth),
    }

    allHealthy := true

    // Check landlord database
    start := time.Now()
    if err := h.dbManager.GetLandlordPool().Ping(ctx); err != nil {
        response.Components["landlord_db"] = ComponentHealth{
            Status: "unhealthy",
            Error:  err.Error(),
        }
        allHealthy = false
    } else {
        response.Components["landlord_db"] = ComponentHealth{
            Status:  "healthy",
            Latency: time.Since(start).String(),
        }
    }

    // Get connection pool stats
    poolStats := h.dbManager.GetStats()
    response.Components["connection_pools"] = ComponentHealth{
        Status: "healthy",
    }

    // Check PostgreSQL connection stats
    pgStats, err := h.dbManager.CheckPostgreSQLConnections(ctx)
    if err != nil {
        response.Components["postgresql"] = ComponentHealth{
            Status: "unknown",
            Error:  err.Error(),
        }
    } else {
        usagePercent := pgStats["usage_percentage"].(string)
        response.Components["postgresql"] = ComponentHealth{
            Status: "healthy",
        }
        // Add warning if usage > 80%
        // (implementation detail)
    }

    // Get circuit breaker stats
    cbStats := h.dbManager.GetCircuitBreakerStats()
    openCircuits := 0
    for _, state := range cbStats {
        if state == "open" {
            openCircuits++
        }
    }
    if openCircuits > 0 {
        response.Components["circuit_breakers"] = ComponentHealth{
            Status: "degraded",
            Error:  fmt.Sprintf("%d circuits open", openCircuits),
        }
    } else {
        response.Components["circuit_breakers"] = ComponentHealth{
            Status: "healthy",
        }
    }

    if allHealthy {
        response.Status = "healthy"
        w.WriteHeader(http.StatusOK)
    } else {
        response.Status = "unhealthy"
        w.WriteHeader(http.StatusServiceUnavailable)
    }

    json.NewEncoder(w).Encode(response)
}
```

### 13.2 Per-Tenant Metrics

**Metrics to Track:**

| Metric | Type | Description |
|--------|------|-------------|
| `request_count_total` | Counter | Total requests per tenant |
| `request_duration_seconds` | Histogram | Request latency per tenant |
| `error_count_total` | Counter | Error count per tenant |
| `db_query_duration_seconds` | Histogram | Database query latency per tenant |
| `connection_pool_size` | Gauge | Connection pool size per tenant |
| `circuit_breaker_state` | Gauge | Circuit breaker state per tenant |
| `rate_limit_exceeded_total` | Counter | Rate limit exceeded count per tenant |

**Implementation:**

```go
// internal/infrastructure/metrics/tenant_metrics.go
package metrics

import (
    "sync"
    "time"
)

type TenantMetrics struct {
    tenantID        string
    requestCount    int64
    errorCount      int64
    totalLatency    time.Duration
    requestLatencies []time.Duration
    mu              sync.RWMutex
}

type MetricsCollector struct {
    tenants map[string]*TenantMetrics
    mu      sync.RWMutex
}

func NewMetricsCollector() *MetricsCollector {
    return &MetricsCollector{
        tenants: make(map[string]*TenantMetrics),
    }
}

func (mc *MetricsCollector) RecordRequest(tenantID string, latency time.Duration, isError bool) {
    mc.mu.Lock()
    tm, exists := mc.tenants[tenantID]
    if !exists {
        tm = &TenantMetrics{tenantID: tenantID}
        mc.tenants[tenantID] = tm
    }
    mc.mu.Unlock()

    tm.mu.Lock()
    defer tm.mu.Unlock()

    tm.requestCount++
    tm.totalLatency += latency
    tm.requestLatencies = append(tm.requestLatencies, latency)

    // Keep only last 1000 latencies for percentile calculation
    if len(tm.requestLatencies) > 1000 {
        tm.requestLatencies = tm.requestLatencies[1:]
    }

    if isError {
        tm.errorCount++
    }
}

func (mc *MetricsCollector) GetTenantStats(tenantID string) map[string]interface{} {
    mc.mu.RLock()
    tm, exists := mc.tenants[tenantID]
    mc.mu.RUnlock()

    if !exists {
        return nil
    }

    tm.mu.RLock()
    defer tm.mu.RUnlock()

    avgLatency := time.Duration(0)
    if tm.requestCount > 0 {
        avgLatency = tm.totalLatency / time.Duration(tm.requestCount)
    }

    return map[string]interface{}{
        "tenant_id":      tenantID,
        "request_count":  tm.requestCount,
        "error_count":    tm.errorCount,
        "error_rate":     float64(tm.errorCount) / float64(tm.requestCount) * 100,
        "avg_latency_ms": avgLatency.Milliseconds(),
        "p95_latency_ms": mc.calculateP95(tm.requestLatencies).Milliseconds(),
    }
}

func (mc *MetricsCollector) calculateP95(latencies []time.Duration) time.Duration {
    if len(latencies) == 0 {
        return 0
    }

    // Simple p95 calculation (should use proper sorting in production)
    sorted := make([]time.Duration, len(latencies))
    copy(sorted, latencies)
    // sort.Slice(sorted, func(i, j int) bool { return sorted[i] < sorted[j] })

    p95Index := int(float64(len(sorted)) * 0.95)
    if p95Index >= len(sorted) {
        p95Index = len(sorted) - 1
    }

    return sorted[p95Index]
}

func (mc *MetricsCollector) GetAllTenantsStats() []map[string]interface{} {
    mc.mu.RLock()
    defer mc.mu.RUnlock()

    var stats []map[string]interface{}
    for tenantID := range mc.tenants {
        if s := mc.GetTenantStats(tenantID); s != nil {
            stats = append(stats, s)
        }
    }
    return stats
}
```

**Metrics Middleware:**

```go
// internal/presentation/http/middleware/metrics.go
package middleware

import (
    "net/http"
    "time"

    "go-multitenant/internal/infrastructure/metrics"
)

func MetricsMiddleware(collector *metrics.MetricsCollector) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            start := time.Now()

            // Wrap response writer to capture status code
            ww := &responseWriter{ResponseWriter: w, statusCode: http.StatusOK}

            next.ServeHTTP(ww, r)

            latency := time.Since(start)
            isError := ww.statusCode >= 400

            // Get tenant ID from context
            if tenantCtx, ok := GetTenantContext(r.Context()); ok {
                collector.RecordRequest(tenantCtx.CorporateID.String(), latency, isError)
            }
        })
    }
}

type responseWriter struct {
    http.ResponseWriter
    statusCode int
}

func (rw *responseWriter) WriteHeader(code int) {
    rw.statusCode = code
    rw.ResponseWriter.WriteHeader(code)
}
```

### 13.3 Metrics Endpoint

```go
// GET /metrics/tenants - Get all tenant metrics
func (h *MetricsHandler) GetTenantMetrics(w http.ResponseWriter, r *http.Request) {
    stats := h.collector.GetAllTenantsStats()
    json.NewEncoder(w).Encode(stats)
}

// GET /metrics/tenants/{tenant_id} - Get specific tenant metrics
func (h *MetricsHandler) GetTenantMetricsByID(w http.ResponseWriter, r *http.Request) {
    tenantID := chi.URLParam(r, "tenant_id")
    stats := h.collector.GetTenantStats(tenantID)
    if stats == nil {
        http.Error(w, "tenant not found", http.StatusNotFound)
        return
    }
    json.NewEncoder(w).Encode(stats)
}
```

---

## Appendix A: Tenant Context Switching Quick Reference

### Request Flow dengan Tenant Context

```
1. Client Request
   ↓
   Header: X-Tenant-Id: 550e8400-e29b-41d4-a716-446655440000
   ↓
2. TenantMiddleware
   ↓
   a. Parse X-Tenant-Id header (UUID)
   b. Query corporates table di landlord DB
      SELECT database FROM corporates WHERE id = $1 AND status = true
   c. Get/Create connection pool untuk tenant database
   d. Store TenantContext di request context
   ↓
3. AuthMiddleware
   ↓
   a. Extract JWT token
   b. Validate user (query dari landlord DB - users table)
   c. Validate user-tenant access (optional)
   ↓
4. Handler
   ↓
   a. Extract TenantContext dari context
   b. Extract tenant pool dari context
   c. Execute queries:
      - Users: Query dari landlord DB
      - Employees: Query dari tenant DB
   ↓
5. Response
```

### Key Components Summary

| Component | Location | Responsibility |
|-----------|----------|----------------|
| **Corporate Entity** | `domain/corporate/entity.go` | Domain model untuk corporate/tenant |
| **Corporate Repository** | `infrastructure/persistence/postgres/corporate_repository.go` | Query corporates di landlord DB |
| **DBManager** | `infrastructure/persistence/db_manager.go` | Manage landlord + tenant DB connections |
| **TenantMiddleware** | `presentation/http/middleware/tenant.go` | Extract X-Tenant-Id, switch DB, set context |
| **TenantContext** | `presentation/http/middleware/tenant.go` | Context struct untuk tenant info |

### Database Schema Locations

| Table | Database | Purpose |
|-------|----------|---------|
| `users` | `landlord` | Global user data (authentication) |
| `corporates` | `landlord` | Tenant registry (id → database name mapping) |
| `employee` | `tenant_*` | Tenant-specific employee data |
| Other tables | `tenant_*` | Tenant-specific data |

### Environment Variables

```bash
# Database Configuration
DB_HOST=localhost
DB_PORT=5432
DB_USER=postgres
DB_PASSWORD=secret
DB_LANDLORD_NAME=landlord  # Nama database landlord

# Connection Pool Configuration
# ⚠️ IMPORTANT: PostgreSQL default max_connections = 100 (TIDAK CUKUP untuk production!)
# 
# Configuration untuk max_connections = 100 (default):
DB_LANDLORD_MAX_CONNS=20      # Landlord pool
DB_LANDLORD_MIN_CONNS=3

DB_TENANT_MAX_CONNS=3         # Per tenant database (sangat kecil!)
DB_TENANT_MIN_CONNS=1

DB_GLOBAL_MAX_TOTAL_CONNS=80   # Total limit (buffer 20 untuk admin)
DB_GLOBAL_MAX_TENANT_POOLS=20  # Max tenant pools

# ⚠️ PRODUCTION: Increase max_connections atau gunakan PgBouncer!

# Connection lifecycle
DB_MAX_CONN_LIFETIME=30m
DB_MAX_CONN_IDLE_TIME=5m
DB_HEALTH_CHECK_PERIOD=1m
```

---

## Appendix C: Database Driver Choice - pgx vs database/sql

### Kenapa Menggunakan `pgx/v5` Bukan `database/sql`?

**Perbedaan Fundamental:**

| Aspek | `database/sql` (Standard Library) | `pgx/v5` (Native Driver) |
|-------|-----------------------------------|--------------------------|
| **Architecture** | Generic database abstraction | Native PostgreSQL protocol |
| **Performance** | ⚠️ Ada overhead wrapper layer | ✅ Direct PostgreSQL protocol, lebih cepat |
| **Type Support** | ⚠️ Limited PostgreSQL types | ✅ Full PostgreSQL native types |
| **Connection Pooling** | ⚠️ Basic, generic | ✅ Advanced, PostgreSQL-optimized |
| **Binary Protocol** | ❌ Tidak support | ✅ Native binary protocol |
| **Error Handling** | Generic errors (`sql.ErrNoRows`) | PostgreSQL-specific errors (`pgx.ErrNoRows`) |
| **Copy Protocol** | ❌ Tidak support | ✅ PostgreSQL COPY protocol support |
| **Listen/Notify** | ❌ Tidak support | ✅ PostgreSQL LISTEN/NOTIFY support |

### Mengapa pgx/v5 Lebih Baik untuk Aplikasi High Performance?

#### 1. **Native PostgreSQL Protocol**
```go
// database/sql: Generic wrapper, ada overhead
db, _ := sql.Open("postgres", dsn)  // Wrapper layer

// pgx: Direct native protocol, zero overhead
pool, _ := pgxpool.New(ctx, dsn)    // Direct PostgreSQL protocol
```

#### 2. **Better Performance**
- **Binary Protocol**: pgx menggunakan binary protocol PostgreSQL, lebih cepat dari text protocol
- **Less Memory Allocation**: Direct type mapping, tidak perlu string conversion
- **Better Connection Pooling**: `pgxpool` lebih efisien daripada `sql.DB`

#### 3. **Full PostgreSQL Features**
```go
// pgx support advanced PostgreSQL features
conn.Listen(ctx, "channel")           // LISTEN/NOTIFY
conn.CopyFrom(...)                    // COPY protocol
conn.SendBatch(...)                   // Batch operations
```

#### 4. **Better Type Support**
- PostgreSQL-specific types: `UUID`, `INET`, `JSONB`, `ARRAY`, dll
- Native type conversion tanpa overhead
- Custom type scanning support

#### 5. **Error Handling**
```go
// database/sql
if err == sql.ErrNoRows { ... }

// pgx (lebih spesifik)
if errors.Is(err, pgx.ErrNoRows) { ... }
if pgErr := pgxError(err); pgErr != nil {
    switch pgErr.Code {
    case "23505": // unique_violation
    case "23503": // foreign_key_violation
    }
}
```

### Benchmark Comparison

| Operation | database/sql + lib/pq | pgx/v5 | Improvement |
|-----------|----------------------|--------|-------------|
| Simple Query | 10,000 ops/s | 15,000 ops/s | **50% faster** |
| Batch Insert | 5,000 ops/s | 8,000 ops/s | **60% faster** |
| Connection Overhead | Higher | Lower | **30% less** |

### Kapan Harus Pakai database/sql?

Gunakan `database/sql` hanya jika:
- ❌ Butuh database portability (swap database vendor)
- ❌ Legacy code yang sudah pakai database/sql
- ❌ Simple application yang tidak butuh performance

**Untuk aplikasi ini:**
- ✅ PostgreSQL-only (tidak butuh portability)
- ✅ High performance requirement
- ✅ Multi-tenant dengan banyak connections
- ✅ Butuh advanced PostgreSQL features

**Kesimpulan: `pgx/v5` adalah pilihan yang tepat!**

### 3.5 Database Migrations

**Migration Tooling Setup:**

**Tool:** `golang-migrate/migrate` - Popular, well-maintained migration tool untuk Go

**Installation:**
```bash
go install -tags 'postgres' github.com/golang-migrate/migrate/v4/cmd/migrate@latest
```

**Struktur Migration Files:**

```
migrations/
├── landlord/
│   ├── 000001_initial_schema.up.sql    # Initial schema (optional, karena existing DB)
│   ├── 000001_initial_schema.down.sql
│   ├── 000002_add_email_index.up.sql   # Future changes
│   ├── 000002_add_email_index.down.sql
│   └── ...
└── tenant/
    ├── 000001_initial_schema.up.sql
    ├── 000001_initial_schema.down.sql
    ├── 000002_add_employee_index.up.sql
    ├── 000002_add_employee_index.down.sql
    └── ...
```

**Migration Commands:**

```bash
# Create new migration
migrate create -ext sql -dir migrations/landlord add_new_column

# Run migrations up
migrate -path migrations/landlord -database "postgres://user:pass@host:port/dbname?sslmode=disable" up

# Rollback last migration
migrate -path migrations/landlord -database "postgres://user:pass@host:port/dbname?sslmode=disable" down 1

# Check migration version
migrate -path migrations/landlord -database "postgres://user:pass@host:port/dbname?sslmode=disable" version
```

**Multi-Database Migration Strategy:**

Karena ada landlord database dan multiple tenant databases, migration strategy:

1. **Landlord Database Migrations:**
   - Run migrations untuk landlord database
   - Migrations untuk tabel `users`, `corporates`, dll

2. **Tenant Database Migrations:**
   - Run migrations untuk setiap tenant database
   - Migrations untuk tabel `employees`, dll (tenant-specific)
   - Script untuk apply ke semua tenant databases

**Migration Workflow:**

1. **Create Migration:**
   ```bash
   migrate create -ext sql -dir migrations/landlord add_column_to_users
   # Creates: 000003_add_column_to_users.up.sql and .down.sql
   ```

2. **Write Migration SQL:**
   ```sql
   -- migrations/landlord/000003_add_column_to_users.up.sql
   ALTER TABLE users ADD COLUMN phone_verified BOOLEAN DEFAULT false;
   ```

   ```sql
   -- migrations/landlord/000003_add_column_to_users.down.sql
   ALTER TABLE users DROP COLUMN phone_verified;
   ```

3. **Run Migration:**
   ```bash
   migrate -path migrations/landlord -database $DATABASE_URL up
   ```

4. **Update Schema Reference:**
   - Update `sqlc/schema/landlord/users.sql` dengan new column
   - Regenerate sqlc code: `make sqlc-generate`
   - Update repository implementation

5. **Commit:**
   - Commit migration files + updated schema files + code changes

**Best Practices:**
- ✅ **Always write down migrations**: Setiap up migration harus ada down migration
- ✅ **Test migrations**: Test up dan down migration sebelum commit
- ✅ **Sync schema files**: Setelah migration, update `sqlc/schema/` files
- ✅ **Version control**: Semua migration files di version control
- ✅ **Tenant migrations**: Apply tenant migrations ke semua tenant databases
- ✅ **Backup before migration**: Backup database sebelum run migration di production

**Important Notes:**

**Initial Setup (Existing Database):**
- Database schema sudah ada, tidak perlu initial migration
- Buat schema reference files di `sqlc/schema/` untuk dokumentasi
- Migration files hanya untuk future schema changes

**Future Schema Changes:**
- Gunakan migration tooling untuk semua schema changes
- Update schema reference files setelah migration
- Regenerate sqlc code setelah migration

### Migration Note (Code Migration)

Jika menemukan kode yang masih pakai `database/sql`:

```go
// ❌ JANGAN
import "database/sql"
if err == sql.ErrNoRows { ... }

// ✅ BENAR
import "github.com/jackc/pgx/v5"
if err == pgx.ErrNoRows { ... }
// atau
if errors.Is(err, pgx.ErrNoRows) { ... }
```

---

## Appendix D: Connection Pool Configuration Quick Reference

### PostgreSQL max_connections Default

⚠️ **CRITICAL:** PostgreSQL default `max_connections = 100` (bukan 1000!)

### Recommended Configurations

| Scenario | PostgreSQL max_connections | App Pool Config | Max Tenants | Solution |
|----------|---------------------------|-----------------|-------------|----------|
| **Development** | 100 (default) | Landlord: 10, Tenant: 3 | ~20 | OK untuk testing |
| **Small Production** | 100 (default) | Landlord: 20, Tenant: 3 | ~20 | Monitor closely |
| **Medium Production** | **200** (increase) | Landlord: 30, Tenant: 3 | ~50 | Increase max_connections |
| **Large Production** | 100-200 + **PgBouncer** | Landlord: 30, Tenant: 3 | Unlimited | **PgBouncer recommended** |

### Key Takeaways

1. **Default max_connections = 100 tidak cukup** untuk production multi-tenant
2. **Pool sangat kecil**: 3 connections per tenant (bukan 10 atau 100)
3. **Production wajib**: Increase max_connections atau gunakan PgBouncer
4. **Memory consideration**: Setiap connection ~10MB RAM
5. **Global limit**: Selalu < max_connections (buffer 20 untuk admin)

---

## Appendix E: Massive Assessment Architecture ⚡ NEW

### Skenario: 100,000 Concurrent Users Assessment

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                    MASSIVE ASSESSMENT ARCHITECTURE                           │
│                    Target: 100,000 concurrent users                          │
│                                                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         LOAD BALANCER                                │   │
│  │                    (nginx / AWS ALB / GCP LB)                        │   │
│  │                                                                      │   │
│  │  Config:                                                             │   │
│  │  - Connection timeout: 30s                                           │   │
│  │  - Keep-alive: enabled                                               │   │
│  │  - Health check: /health                                             │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                                    │                                         │
│                    ┌───────────────┼───────────────┐                        │
│                    ▼               ▼               ▼                        │
│  ┌──────────────────┐ ┌──────────────────┐ ┌──────────────────┐            │
│  │   Go Instance 1  │ │   Go Instance 2  │ │   Go Instance N  │            │
│  │   (1000 req/s)   │ │   (1000 req/s)   │ │   (1000 req/s)   │            │
│  │                  │ │                  │ │                  │            │
│  │  - Per-user      │ │  - Per-user      │ │  - Per-user      │            │
│  │    rate limit    │ │    rate limit    │ │    rate limit    │            │
│  │  - Circuit       │ │  - Circuit       │ │  - Circuit       │            │
│  │    breaker       │ │    breaker       │ │    breaker       │            │
│  └──────────────────┘ └──────────────────┘ └──────────────────┘            │
│           │                   │                    │                        │
│           └───────────────────┼────────────────────┘                        │
│                               ▼                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                         PgBouncer                                    │   │
│  │                    (Connection Pooler)                               │   │
│  │                                                                      │   │
│  │  Config:                                                             │   │
│  │  - pool_mode: transaction                                            │   │
│  │  - max_client_conn: 5000                                             │   │
│  │  - default_pool_size: 50                                             │   │
│  │  - max_db_connections: 200                                           │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
│                               │                                              │
│                               ▼                                              │
│  ┌─────────────────────────────────────────────────────────────────────┐   │
│  │                      PostgreSQL                                      │   │
│  │                  (max_connections: 200)                              │   │
│  │                                                                      │   │
│  │  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐                 │   │
│  │  │  landlord   │  │  tenant_1   │  │  tenant_N   │                 │   │
│  │  │  database   │  │  database   │  │  database   │                 │   │
│  │  └─────────────┘  └─────────────┘  └─────────────┘                 │   │
│  └─────────────────────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────────────────────┘
```

### Capacity Planning

**Assumptions:**
- Assessment duration: 2 hours
- Users submit answer every 30-60 seconds
- Peak: 10% users submit simultaneously at end

| Users | Normal Load | Peak Load | Required Instances | PgBouncer | PostgreSQL |
|-------|-------------|-----------|-------------------|-----------|------------|
| 5,000 | 170 req/s | 500 req/s | 2-3 | Optional | max_conn: 100 |
| 10,000 | 330 req/s | 1,000 req/s | 3-4 | Recommended | max_conn: 150 |
| 50,000 | 1,670 req/s | 5,000 req/s | 8-10 | **Required** | max_conn: 200 |
| 100,000 | 3,330 req/s | 10,000 req/s | 15-20 | **Required** | max_conn: 300+ |

### Configuration untuk Massive Assessment

**1. Application Configuration:**

```bash
# .env for massive assessment

# Server
PORT=8080
ENV=production

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# DATABASE - Connect via PgBouncer, NOT direct to PostgreSQL!
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
DB_HOST=pgbouncer.internal          # PgBouncer host
DB_PORT=6432                         # PgBouncer port (NOT 5432!)
DB_USER=app_user
DB_PASSWORD=secret
DB_LANDLORD_NAME=landlord

# Connection Pool - LARGER pools karena via PgBouncer
DB_LANDLORD_MAX_CONNS=50            # PgBouncer handles multiplexing
DB_LANDLORD_MIN_CONNS=10
DB_TENANT_MAX_CONNS=20              # Per tenant, via PgBouncer
DB_TENANT_MIN_CONNS=5

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# RATE LIMITING - Per-user, NOT per-tenant!
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
RATE_LIMIT_MODE=per_user            # NOT per_tenant!
RATE_LIMIT_REQUESTS_PER_SECOND=20   # Per user
RATE_LIMIT_BURST_SIZE=50            # Per user burst

# Assessment endpoints - no rate limit atau very high
RATE_LIMIT_ASSESSMENT_ENABLED=false # Disable untuk assessment endpoints

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# TIMEOUTS - Adjusted for high load
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
HTTP_READ_TIMEOUT=30s
HTTP_WRITE_TIMEOUT=30s
HTTP_IDLE_TIMEOUT=120s
DB_QUERY_TIMEOUT=10s

# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
# GRACEFUL SHUTDOWN - Longer for draining
# ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
SHUTDOWN_GRACE_PERIOD=60s           # Longer untuk drain in-flight
SHUTDOWN_MAX_TIME=120s
```

**2. PgBouncer Configuration:**

```ini
# /etc/pgbouncer/pgbouncer.ini

[databases]
landlord = host=postgres.internal port=5432 dbname=landlord
tenant_* = host=postgres.internal port=5432

[pgbouncer]
listen_addr = 0.0.0.0
listen_port = 6432

# Authentication
auth_type = md5
auth_file = /etc/pgbouncer/userlist.txt

# Pool mode - TRANSACTION is best for high concurrency
pool_mode = transaction

# Connection limits
max_client_conn = 5000              # Max connections from app instances
default_pool_size = 50              # Connections per database
min_pool_size = 10
reserve_pool_size = 10
reserve_pool_timeout = 3

# PostgreSQL limits
max_db_connections = 200            # Total to PostgreSQL (< max_connections)

# Timeouts
server_connect_timeout = 3
server_idle_timeout = 600
server_lifetime = 3600
client_idle_timeout = 0
client_login_timeout = 60
query_timeout = 30
query_wait_timeout = 60

# Logging
log_connections = 0                 # Disable for performance
log_disconnections = 0
log_pooler_errors = 1
stats_period = 60
```

**3. PostgreSQL Configuration:**

```ini
# postgresql.conf for massive assessment

# Connection limits
max_connections = 300               # Higher untuk support PgBouncer + admin

# Memory - Adjusted for many connections
shared_buffers = 4GB                # 25% of RAM
work_mem = 16MB                     # Reduced karena banyak connections
maintenance_work_mem = 512MB
effective_cache_size = 12GB         # 75% of RAM

# WAL - Optimized for write-heavy assessment
wal_buffers = 64MB
checkpoint_completion_target = 0.9
max_wal_size = 4GB
min_wal_size = 1GB

# Query planner
random_page_cost = 1.1              # SSD storage
effective_io_concurrency = 200      # SSD storage

# Parallelism
max_worker_processes = 8
max_parallel_workers_per_gather = 4
max_parallel_workers = 8
```

### Rate Limiting Strategy untuk Assessment

```go
// internal/presentation/http/middleware/rate_limit_assessment.go

// AssessmentRateLimitMiddleware - Per-user rate limiting untuk assessment
func AssessmentRateLimitMiddleware(limiter *resilience.PerUserRateLimiter) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            // Skip rate limiting untuk health checks
            if strings.HasPrefix(r.URL.Path, "/health") {
                next.ServeHTTP(w, r)
                return
            }

            // Get user ID dari auth context (bukan tenant ID!)
            userID := getUserIDFromContext(r.Context())
            if userID == "" {
                // No user context, skip rate limiting
                next.ServeHTTP(w, r)
                return
            }

            // Rate limit per USER, bukan per tenant
            if !limiter.AllowUser(userID) {
                w.Header().Set("Retry-After", "1")
                w.Header().Set("X-RateLimit-Limit-User", "20")
                http.Error(w, "rate limit exceeded for user", http.StatusTooManyRequests)
                return
            }

            next.ServeHTTP(w, r)
        })
    }
}

// PerUserRateLimiter manages rate limiters per user
type PerUserRateLimiter struct {
    config   PerUserRateLimiterConfig
    buckets  map[string]*TokenBucket // user ID -> bucket
    mu       sync.RWMutex
}

func (rl *PerUserRateLimiter) AllowUser(userID string) bool {
    rl.mu.Lock()
    bucket, exists := rl.buckets[userID]
    if !exists {
        bucket = NewTokenBucket(rl.config.BurstSize, rl.config.RequestsPerSecond)
        rl.buckets[userID] = bucket
    }
    rl.mu.Unlock()

    return bucket.Allow()
}
```

### Horizontal Scaling Options

#### Option 1: Google Cloud Run (RECOMMENDED) ⚡

**Mengapa Cloud Run?**
- ✅ Auto-scaling 0 → 1000 instances
- ✅ Pay per use (hemat saat tidak ada assessment)
- ✅ Managed infrastructure
- ✅ Built-in load balancing
- ✅ Native GCP integration

**⚠️ CRITICAL: Database Connection di Cloud Run**

```
┌─────────────────────────────────────────────────────────────────────────┐
│  ❌ PROBLEM: Cloud Run + Direct PostgreSQL = DISASTER!                  │
│                                                                          │
│  - Cloud Run auto-scale ke 100 instances                                │
│  - Setiap instance: 10 connections                                      │
│  - Total: 1000 connections → PostgreSQL CRASH!                          │
│                                                                          │
│  ✅ SOLUTION OPTIONS:                                                    │
│                                                                          │
│  1. Cloud SQL + Connection Pooling (Built-in)                           │
│     - Gunakan Cloud SQL Auth Proxy sidecar                              │
│     - Enable "Cloud SQL connections" di Cloud Run                       │
│                                                                          │
│  2. AlloyDB (Recommended untuk high performance)                        │
│     - Built-in connection pooling                                       │
│     - PostgreSQL compatible                                             │
│     - Better performance untuk high concurrency                         │
│                                                                          │
│  3. Self-managed PgBouncer (di Cloud Run atau GKE)                     │
│     - Full control                                                      │
│     - More complex setup                                                │
└─────────────────────────────────────────────────────────────────────────┘
```

**Cloud Run Service Configuration:**

```yaml
# cloud-run-service.yaml
apiVersion: serving.knative.dev/v1
kind: Service
metadata:
  name: go-multitenant
  annotations:
    # Auto-scaling configuration
    autoscaling.knative.dev/minScale: "2"        # Min instances (avoid cold start)
    autoscaling.knative.dev/maxScale: "100"      # Max instances untuk assessment
    autoscaling.knative.dev/target: "80"         # Target concurrent requests per instance
spec:
  template:
    metadata:
      annotations:
        # Cloud SQL connection
        run.googleapis.com/cloudsql-instances: "project:region:instance"
        # CPU always allocated (better for connection pools)
        run.googleapis.com/cpu-throttling: "false"
        # Startup CPU boost
        run.googleapis.com/startup-cpu-boost: "true"
    spec:
      containerConcurrency: 80                    # Max concurrent requests per instance
      timeoutSeconds: 300                         # Request timeout
      containers:
      - image: gcr.io/PROJECT/go-multitenant:latest
        ports:
        - containerPort: 8080
        resources:
          limits:
            cpu: "2"                              # 2 vCPU
            memory: "2Gi"                         # 2GB RAM
        env:
        # Database - via Cloud SQL Proxy (Unix socket)
        - name: DB_HOST
          value: "/cloudsql/project:region:instance"
        - name: DB_PORT
          value: "5432"
        - name: DB_USER
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: username
        - name: DB_PASSWORD
          valueFrom:
            secretKeyRef:
              name: db-credentials
              key: password

        # Connection Pool - SMALLER karena banyak instances!
        - name: DB_LANDLORD_MAX_CONNS
          value: "5"                              # Per instance (100 instances × 5 = 500)
        - name: DB_TENANT_MAX_CONNS
          value: "3"                              # Per tenant per instance

        # Rate Limiting
        - name: RATE_LIMIT_MODE
          value: "per_user"
        - name: RATE_LIMIT_REQUESTS_PER_SECOND
          value: "20"

        # Graceful shutdown
        - name: SHUTDOWN_GRACE_PERIOD
          value: "10s"                            # Cloud Run max 10s

        startupProbe:
          httpGet:
            path: /health
            port: 8080
          initialDelaySeconds: 0
          periodSeconds: 1
          timeoutSeconds: 3
          failureThreshold: 30
        livenessProbe:
          httpGet:
            path: /health/live
            port: 8080
          periodSeconds: 10
```

**Deploy dengan gcloud:**

```bash
# Deploy Cloud Run service
gcloud run deploy go-multitenant \
  --image gcr.io/PROJECT/go-multitenant:latest \
  --platform managed \
  --region asia-southeast1 \
  --allow-unauthenticated \
  --min-instances 2 \
  --max-instances 100 \
  --concurrency 80 \
  --cpu 2 \
  --memory 2Gi \
  --timeout 300 \
  --set-cloudsql-instances PROJECT:REGION:INSTANCE \
  --set-env-vars "DB_HOST=/cloudsql/PROJECT:REGION:INSTANCE" \
  --set-env-vars "RATE_LIMIT_MODE=per_user" \
  --set-secrets "DB_PASSWORD=db-password:latest"

# Set auto-scaling untuk assessment
gcloud run services update go-multitenant \
  --min-instances 10 \
  --max-instances 200
```

**Cloud Run Connection Pool Strategy:**

```go
// ⚠️ CRITICAL: Pool size harus SANGAT KECIL di Cloud Run!
// Karena banyak instances, setiap instance hanya dapat sedikit connections

type CloudRunDBConfig struct {
    // Landlord pool - sangat kecil per instance
    LandlordMaxConns int // 5 per instance (100 instances = 500 total)
    LandlordMinConns int // 1 per instance

    // Tenant pool - minimal
    TenantMaxConns   int // 2-3 per tenant per instance
    TenantMinConns   int // 1 per tenant per instance
}

func CloudRunDBConfig() *DBConfig {
    return &DBConfig{
        // Via Cloud SQL Proxy Unix socket
        Host:     os.Getenv("DB_HOST"), // "/cloudsql/project:region:instance"
        Port:     5432,

        // VERY SMALL pools - Cloud Run scales horizontally!
        LandlordMaxConns: 5,   // Small! Many instances
        LandlordMinConns: 1,
        TenantMaxConns:   3,   // Small! Many instances
        TenantMinConns:   1,

        // Shorter timeouts for Cloud Run
        MaxConnLifetime:   15 * time.Minute,
        MaxConnIdleTime:   5 * time.Minute,
        HealthCheckPeriod: 30 * time.Second,
    }
}
```

**Cloud Run Capacity Planning:**

| Concurrent Users | Cloud Run Instances | Pool per Instance | Total DB Connections |
|------------------|--------------------|--------------------|---------------------|
| 5,000 | 10-20 | Landlord: 5, Tenant: 3 | ~150 |
| 10,000 | 20-40 | Landlord: 5, Tenant: 3 | ~300 |
| 50,000 | 80-150 | Landlord: 5, Tenant: 3 | ~750 |
| 100,000 | 150-250 | Landlord: 5, Tenant: 3 | ~1250 |

**⚠️ Untuk 100,000 users dengan Cloud Run:**
- Cloud SQL max_connections: **1500+** (atau gunakan AlloyDB)
- Atau gunakan **AlloyDB** dengan built-in connection pooling

**Cloud Run Environment Variables:**

```bash
# .env.cloudrun
ENV=production

# Database - Cloud SQL via Unix socket
DB_HOST=/cloudsql/project-id:asia-southeast1:instance-name
DB_PORT=5432
DB_USER=app_user
DB_LANDLORD_NAME=landlord

# Connection Pool - SMALL karena auto-scaling!
DB_LANDLORD_MAX_CONNS=5
DB_LANDLORD_MIN_CONNS=1
DB_TENANT_MAX_CONNS=3
DB_TENANT_MIN_CONNS=1

# Rate Limiting - Per user untuk assessment
RATE_LIMIT_MODE=per_user
RATE_LIMIT_REQUESTS_PER_SECOND=20
RATE_LIMIT_BURST_SIZE=50

# Timeouts - Adjusted untuk Cloud Run
HTTP_READ_TIMEOUT=30s
HTTP_WRITE_TIMEOUT=30s
DB_QUERY_TIMEOUT=10s

# Graceful Shutdown - Cloud Run gives max 10s
SHUTDOWN_GRACE_PERIOD=10s
SHUTDOWN_MAX_TIME=10s
```

**Cloud SQL Configuration untuk High Concurrency:**

```bash
# Increase Cloud SQL max_connections via gcloud
gcloud sql instances patch INSTANCE_NAME \
  --database-flags max_connections=1500

# Atau via Console:
# Cloud SQL > Instance > Edit > Flags > max_connections = 1500
```

**AlloyDB Alternative (Recommended untuk 100K+ users):**

```bash
# AlloyDB memiliki built-in connection pooling
# Tidak perlu worry tentang max_connections

gcloud alloydb instances create primary-instance \
  --cluster=assessment-cluster \
  --region=asia-southeast1 \
  --instance-type=PRIMARY \
  --cpu-count=8 \
  --database-flags=max_connections=2000
```

#### Option 2: Kubernetes (GKE) dengan HPA

```yaml
# k8s/deployment-assessment.yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: go-multitenant-assessment
spec:
  replicas: 10  # Start dengan 10, HPA akan scale up
  selector:
    matchLabels:
      app: go-multitenant
  template:
    metadata:
      labels:
        app: go-multitenant
    spec:
      containers:
      - name: app
        image: go-multitenant:latest
        resources:
          requests:
            cpu: "500m"
            memory: "512Mi"
          limits:
            cpu: "2000m"
            memory: "2Gi"
        ports:
        - containerPort: 8080
        livenessProbe:
          httpGet:
            path: /health/live
            port: 8080
          initialDelaySeconds: 5
          periodSeconds: 10
        readinessProbe:
          httpGet:
            path: /health/ready
            port: 8080
          initialDelaySeconds: 5
          periodSeconds: 5
        env:
        - name: DB_HOST
          value: "pgbouncer.internal"  # Via PgBouncer!
        - name: RATE_LIMIT_MODE
          value: "per_user"
---
apiVersion: autoscaling/v2
kind: HorizontalPodAutoscaler
metadata:
  name: go-multitenant-hpa
spec:
  scaleTargetRef:
    apiVersion: apps/v1
    kind: Deployment
    name: go-multitenant-assessment
  minReplicas: 10
  maxReplicas: 100
  metrics:
  - type: Resource
    resource:
      name: cpu
      target:
        type: Utilization
        averageUtilization: 70
```

### Cloud Run vs Kubernetes Comparison

| Aspect | Cloud Run | GKE + HPA |
|--------|-----------|-----------|
| **Setup Complexity** | Simple | Complex |
| **Auto-scaling Speed** | Fast (seconds) | Medium (minutes) |
| **Min Cost** | $0 (scale to 0) | Always running nodes |
| **Max Instances** | 1000 | Unlimited |
| **Cold Start** | Yes (mitigate with min instances) | No |
| **Connection Pool** | Small per instance | Larger with PgBouncer |
| **Best For** | Bursty workloads, cost optimization | Steady high load |

**Recommendation untuk Assessment:**
- **Cloud Run** jika assessment tidak terjadwal rutin (hemat biaya)
- **GKE** jika butuh predictable performance dan ada budget tetap

### Pre-Assessment Checklist

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    PRE-ASSESSMENT CHECKLIST                              │
│                    (Run before massive assessment)                       │
│                                                                          │
│  ═══════════════════════════════════════════════════════════════════    │
│  CLOUD RUN DEPLOYMENT                                                    │
│  ═══════════════════════════════════════════════════════════════════    │
│                                                                          │
│  Infrastructure:                                                         │
│  [ ] Cloud Run service deployed                                         │
│  [ ] Min instances set (10+ untuk assessment)                           │
│  [ ] Max instances set (100-200)                                        │
│  [ ] Cloud SQL connection configured                                    │
│  [ ] Cloud SQL max_connections increased (1500+)                        │
│  [ ] CPU throttling disabled (run.googleapis.com/cpu-throttling=false) │
│                                                                          │
│  Configuration:                                                          │
│  [ ] Rate limiting mode: per_user (NOT per_tenant!)                     │
│  [ ] Connection pool: SMALL (5 landlord, 3 tenant per instance)        │
│  [ ] Timeouts: adjusted (30s request, 10s DB query)                    │
│  [ ] Graceful shutdown: 10s (Cloud Run limit)                          │
│                                                                          │
│  Scaling Test:                                                           │
│  [ ] Test scale up dari min → max instances                             │
│  [ ] Verify cold start time acceptable                                  │
│  [ ] Test connection pool under load                                    │
│                                                                          │
│  ═══════════════════════════════════════════════════════════════════    │
│  KUBERNETES DEPLOYMENT (Alternative)                                     │
│  ═══════════════════════════════════════════════════════════════════    │
│                                                                          │
│  Infrastructure:                                                         │
│  [ ] PgBouncer deployed dan healthy                                     │
│  [ ] PostgreSQL max_connections increased (300+)                        │
│  [ ] Application instances scaled (10+ pods)                            │
│  [ ] HPA configured dan tested                                          │
│  [ ] Load balancer health checks working                                │
│                                                                          │
│  ═══════════════════════════════════════════════════════════════════    │
│  COMMON CHECKS (Both platforms)                                          │
│  ═══════════════════════════════════════════════════════════════════    │
│                                                                          │
│  Monitoring:                                                             │
│  [ ] Cloud Monitoring / Metrics dashboard ready                         │
│  [ ] Alerts configured (latency > 500ms, error rate > 1%)              │
│  [ ] On-call team notified                                              │
│  [ ] Log-based alerts untuk critical errors                             │
│                                                                          │
│  Load Testing:                                                           │
│  [ ] Load test completed (target: 150% expected load)                   │
│  [ ] Peak test (50% users submit simultaneously)                        │
│  [ ] Connection pool behavior verified                                  │
│  [ ] Rollback plan ready                                                │
│                                                                          │
│  Database:                                                               │
│  [ ] Indexes verified untuk assessment queries                          │
│  [ ] VACUUM/ANALYZE run recently                                        │
│  [ ] Backup completed                                                   │
│  [ ] Read replica ready (optional, untuk read-heavy)                   │
│                                                                          │
│  Application:                                                            │
│  [ ] Rate limit mode: per_user ✓                                       │
│  [ ] Circuit breaker configured ✓                                      │
│  [ ] Health endpoints responding ✓                                     │
│  [ ] Secrets configured via Secret Manager ✓                           │
└─────────────────────────────────────────────────────────────────────────┘
```

### Cloud Run Quick Commands

```bash
# ═══════════════════════════════════════════════════════════════════
# PRE-ASSESSMENT: Scale up
# ═══════════════════════════════════════════════════════════════════

# Increase min instances sebelum assessment
gcloud run services update go-multitenant \
  --region asia-southeast1 \
  --min-instances 20 \
  --max-instances 200

# Increase Cloud SQL connections
gcloud sql instances patch INSTANCE \
  --database-flags max_connections=1500

# ═══════════════════════════════════════════════════════════════════
# POST-ASSESSMENT: Scale down (save cost)
# ═══════════════════════════════════════════════════════════════════

# Reduce instances setelah assessment
gcloud run services update go-multitenant \
  --region asia-southeast1 \
  --min-instances 2 \
  --max-instances 50

# Reduce Cloud SQL connections
gcloud sql instances patch INSTANCE \
  --database-flags max_connections=200

# ═══════════════════════════════════════════════════════════════════
# MONITORING
# ═══════════════════════════════════════════════════════════════════

# Check current instances
gcloud run services describe go-multitenant \
  --region asia-southeast1 \
  --format="value(status.traffic[0].latestRevision)"

# Check Cloud SQL connections
gcloud sql operations list --instance=INSTANCE --limit=5

# View logs
gcloud logging read "resource.type=cloud_run_revision AND resource.labels.service_name=go-multitenant" \
  --limit 100
```
```

### Summary: Configuration Comparison

| Aspect | Normal Config | Massive Assessment Config |
|--------|---------------|---------------------------|
| **Rate Limiting** | Per-tenant (100 req/s) | **Per-user (20 req/s)** |
| **Connection Pool** | Direct to PostgreSQL | **Via PgBouncer** |
| **Tenant Pool Size** | 3 connections | **20 connections** (via PgBouncer) |
| **App Instances** | 2-3 | **10-30** (auto-scaled) |
| **PostgreSQL max_conn** | 100-200 | **300+** |
| **PgBouncer** | Optional | **Required** |

---

## Appendix F: Complete Configuration Reference ⚡ NEW

### Master Environment Variables List

Semua konfigurasi dalam satu tempat untuk easy reference dan validation.

```bash
# ═══════════════════════════════════════════════════════════════════════════
#                    COMPLETE CONFIGURATION REFERENCE
#                    go-multitenant Application
# ═══════════════════════════════════════════════════════════════════════════

# ───────────────────────────────────────────────────────────────────────────
# 1. APPLICATION
# ───────────────────────────────────────────────────────────────────────────
APP_ENV=production                    # development | staging | production
APP_PORT=8080                         # HTTP server port
LOG_LEVEL=info                        # debug | info | warn | error
LOG_FORMAT=json                       # json | text

# ───────────────────────────────────────────────────────────────────────────
# 2. DATABASE - Connection
# ───────────────────────────────────────────────────────────────────────────
DB_HOST=localhost                     # PostgreSQL host (or Unix socket path)
DB_PORT=5432                          # PostgreSQL port
DB_USER=postgres                      # Database user
DB_PASSWORD=secret                    # Database password (use Secret Manager!)
DB_LANDLORD_NAME=landlord             # Landlord database name
DB_SSL_MODE=disable                   # disable | require | verify-full

# ───────────────────────────────────────────────────────────────────────────
# 3. DATABASE - Connection Pool (Landlord)
# ───────────────────────────────────────────────────────────────────────────
DB_LANDLORD_MAX_CONNS=20              # Max connections to landlord DB
DB_LANDLORD_MIN_CONNS=3               # Min connections to landlord DB

# ───────────────────────────────────────────────────────────────────────────
# 4. DATABASE - Connection Pool (Tenant)
# ───────────────────────────────────────────────────────────────────────────
DB_TENANT_MAX_CONNS=3                 # Max connections per tenant DB (SMALL!)
DB_TENANT_MIN_CONNS=1                 # Min connections per tenant DB

# ───────────────────────────────────────────────────────────────────────────
# 5. DATABASE - Global Limits
# ───────────────────────────────────────────────────────────────────────────
DB_GLOBAL_MAX_TOTAL_CONNS=80          # Total max connections (all pools)
DB_GLOBAL_MAX_TENANT_POOLS=20         # Max cached tenant pools

# ───────────────────────────────────────────────────────────────────────────
# 6. DATABASE - Connection Lifecycle
# ───────────────────────────────────────────────────────────────────────────
DB_MAX_CONN_LIFETIME=30m              # Max connection lifetime
DB_MAX_CONN_IDLE_TIME=5m              # Close idle connections after
DB_HEALTH_CHECK_PERIOD=1m             # Health check interval
DB_QUERY_TIMEOUT=10s                  # Query execution timeout
DB_CONNECT_TIMEOUT=5s                 # Connection timeout

# ───────────────────────────────────────────────────────────────────────────
# 7. RATE LIMITING - Mode
# ───────────────────────────────────────────────────────────────────────────
RATE_LIMIT_ENABLED=true               # Enable/disable rate limiting
RATE_LIMIT_MODE=hybrid                # hybrid | per_tenant | per_user

# ───────────────────────────────────────────────────────────────────────────
# 8. RATE LIMITING - Per-Tenant (Layer 1)
# ───────────────────────────────────────────────────────────────────────────
RATE_LIMIT_TENANT_DEFAULT=500         # Default tenant limit (req/s)
RATE_LIMIT_TENANT_FREE=100            # Free tier (req/s)
RATE_LIMIT_TENANT_STANDARD=500        # Standard tier (req/s)
RATE_LIMIT_TENANT_ASSESSMENT=5000     # Assessment mode (req/s)
RATE_LIMIT_TENANT_ENTERPRISE=10000    # Enterprise tier (req/s)
RATE_LIMIT_TENANT_BURST_MULTIPLIER=2  # Burst = limit × multiplier

# ───────────────────────────────────────────────────────────────────────────
# 9. RATE LIMITING - Per-User (Layer 2)
# ───────────────────────────────────────────────────────────────────────────
RATE_LIMIT_USER_REQUESTS_PER_SECOND=20  # Per user limit (req/s)
RATE_LIMIT_USER_BURST_SIZE=50           # Per user burst capacity

# ───────────────────────────────────────────────────────────────────────────
# 10. CIRCUIT BREAKER
# ───────────────────────────────────────────────────────────────────────────
CIRCUIT_BREAKER_ENABLED=true          # Enable/disable circuit breaker
CIRCUIT_BREAKER_FAILURE_THRESHOLD=5   # Failures before opening
CIRCUIT_BREAKER_SUCCESS_THRESHOLD=2   # Successes to close (half-open)
CIRCUIT_BREAKER_TIMEOUT=30s           # Time in open state before half-open
CIRCUIT_BREAKER_MAX_HALF_OPEN_REQUESTS=3  # Max requests in half-open

# ───────────────────────────────────────────────────────────────────────────
# 11. CACHE - L1 (In-Memory)
# ───────────────────────────────────────────────────────────────────────────
CACHE_L1_ENABLED=true                 # Enable in-memory cache
CACHE_L1_MAX_ENTRIES=10000            # Maximum cache entries
CACHE_L1_CLEANUP_INTERVAL=1m          # Cleanup expired entries interval

# Cache TTLs (per entity type)
CACHE_TTL_CORPORATE=5m                # Corporate/tenant lookup
CACHE_TTL_USER=2m                     # User data
CACHE_TTL_PERMISSION=1m               # User permissions
CACHE_TTL_EMPLOYEE_LIST=30s           # Employee list

# ───────────────────────────────────────────────────────────────────────────
# 12. CACHE - L2 (Redis) - Optional
# ───────────────────────────────────────────────────────────────────────────
CACHE_L2_ENABLED=false                # Enable Redis cache
REDIS_URL=redis://localhost:6379      # Redis connection URL
REDIS_PASSWORD=                       # Redis password (use Secret Manager!)
REDIS_DB=0                            # Redis database number
REDIS_MAX_RETRIES=3                   # Max connection retries
REDIS_DIAL_TIMEOUT=5s                 # Connection timeout
REDIS_READ_TIMEOUT=3s                 # Read timeout
REDIS_WRITE_TIMEOUT=3s                # Write timeout
REDIS_POOL_SIZE=10                    # Connection pool size
REDIS_MIN_IDLE_CONNS=2                # Min idle connections

# ───────────────────────────────────────────────────────────────────────────
# 13. HTTP SERVER
# ───────────────────────────────────────────────────────────────────────────
HTTP_READ_TIMEOUT=30s                 # Request read timeout
HTTP_WRITE_TIMEOUT=30s                # Response write timeout
HTTP_IDLE_TIMEOUT=120s                # Keep-alive idle timeout
HTTP_MAX_HEADER_BYTES=1048576         # Max header size (1MB)
HTTP_ENABLE_COMPRESSION=true          # Enable gzip compression

# ───────────────────────────────────────────────────────────────────────────
# 14. GRACEFUL SHUTDOWN
# ───────────────────────────────────────────────────────────────────────────
SHUTDOWN_GRACE_PERIOD=30s             # Wait for in-flight requests
SHUTDOWN_DB_TIMEOUT=10s               # DB close timeout
SHUTDOWN_CACHE_TIMEOUT=5s             # Cache close timeout
SHUTDOWN_MAX_TIME=60s                 # Max total shutdown time

# ───────────────────────────────────────────────────────────────────────────
# 15. HEALTH CHECK
# ───────────────────────────────────────────────────────────────────────────
HEALTH_CHECK_TIMEOUT=5s               # Timeout for health checks
HEALTH_CHECK_DB_ENABLED=true          # Check database in readiness
HEALTH_CHECK_CACHE_ENABLED=true       # Check cache in readiness

# ───────────────────────────────────────────────────────────────────────────
# 16. MONITORING & ALERTING
# ───────────────────────────────────────────────────────────────────────────
METRICS_ENABLED=true                  # Enable metrics collection
METRICS_PATH=/metrics                 # Metrics endpoint path

# Alert Thresholds (for monitoring systems)
ALERT_LATENCY_P95_THRESHOLD_MS=150    # Latency p95 alert threshold
ALERT_LATENCY_P99_THRESHOLD_MS=300    # Latency p99 alert threshold
ALERT_ERROR_RATE_THRESHOLD_PERCENT=1  # Error rate alert threshold
ALERT_POOL_UTILIZATION_THRESHOLD=80   # Connection pool alert threshold
ALERT_CIRCUIT_BREAKER_OPEN=true       # Alert when circuit opens

# ───────────────────────────────────────────────────────────────────────────
# 17. SECURITY
# ───────────────────────────────────────────────────────────────────────────
JWT_SECRET=your-secret-key            # JWT signing secret (use Secret Manager!)
JWT_EXPIRY=24h                        # JWT token expiry
JWT_REFRESH_EXPIRY=168h               # Refresh token expiry (7 days)

# ───────────────────────────────────────────────────────────────────────────
# 18. SECRET MANAGEMENT
# ───────────────────────────────────────────────────────────────────────────
SECRET_MANAGER_TYPE=env               # env | gcp | vault
GCP_PROJECT_ID=                       # GCP project (if using GCP Secret Manager)
VAULT_ADDR=                           # Vault address (if using Vault)
VAULT_TOKEN=                          # Vault token (if using Vault)
VAULT_PATH_PREFIX=secret/data/app     # Vault KV path prefix
```

### Configuration by Environment

#### Development (.env.development)

```bash
APP_ENV=development
LOG_LEVEL=debug
LOG_FORMAT=text

# Database - local PostgreSQL
DB_HOST=localhost
DB_PORT=5432
DB_LANDLORD_MAX_CONNS=10
DB_TENANT_MAX_CONNS=3
DB_GLOBAL_MAX_TENANT_POOLS=10

# Rate Limiting - relaxed
RATE_LIMIT_MODE=hybrid
RATE_LIMIT_TENANT_DEFAULT=1000
RATE_LIMIT_USER_REQUESTS_PER_SECOND=50

# Circuit Breaker - faster recovery for testing
CIRCUIT_BREAKER_TIMEOUT=10s

# Cache - in-memory only
CACHE_L1_ENABLED=true
CACHE_L2_ENABLED=false

# Graceful Shutdown - shorter
SHUTDOWN_GRACE_PERIOD=5s
SHUTDOWN_MAX_TIME=15s
```

#### Production - Normal (.env.production)

```bash
APP_ENV=production
LOG_LEVEL=info
LOG_FORMAT=json

# Database - via PgBouncer recommended
DB_HOST=pgbouncer.internal
DB_PORT=6432
DB_LANDLORD_MAX_CONNS=30
DB_TENANT_MAX_CONNS=10
DB_GLOBAL_MAX_TENANT_POOLS=50

# Rate Limiting - hybrid mode
RATE_LIMIT_MODE=hybrid
RATE_LIMIT_TENANT_DEFAULT=500

# Cache - with Redis
CACHE_L1_ENABLED=true
CACHE_L2_ENABLED=true
REDIS_URL=redis://redis.internal:6379

# Secret Management
SECRET_MANAGER_TYPE=gcp
GCP_PROJECT_ID=my-project
```

#### Production - Cloud Run (.env.cloudrun)

```bash
APP_ENV=production
LOG_LEVEL=info

# Database - Cloud SQL via Unix socket
DB_HOST=/cloudsql/project:region:instance
DB_PORT=5432
DB_LANDLORD_MAX_CONNS=5              # SMALL! Many instances
DB_TENANT_MAX_CONNS=3
DB_GLOBAL_MAX_TENANT_POOLS=20

# Rate Limiting - per-user for assessment
RATE_LIMIT_MODE=hybrid

# Graceful Shutdown - Cloud Run limit
SHUTDOWN_GRACE_PERIOD=10s
SHUTDOWN_MAX_TIME=10s

# Secret Management
SECRET_MANAGER_TYPE=gcp
```

### Configuration Validation

```go
// internal/infrastructure/config/validation.go
package config

import (
    "errors"
    "fmt"
    "time"
)

func ValidateConfig(cfg *Config) error {
    var errs []error

    // Database validation
    if cfg.DB.LandlordMaxConns < cfg.DB.LandlordMinConns {
        errs = append(errs, errors.New("DB_LANDLORD_MAX_CONNS must be >= DB_LANDLORD_MIN_CONNS"))
    }
    if cfg.DB.TenantMaxConns < cfg.DB.TenantMinConns {
        errs = append(errs, errors.New("DB_TENANT_MAX_CONNS must be >= DB_TENANT_MIN_CONNS"))
    }

    // Rate limiting validation
    if cfg.RateLimit.UserRequestsPerSecond <= 0 {
        errs = append(errs, errors.New("RATE_LIMIT_USER_REQUESTS_PER_SECOND must be > 0"))
    }
    if cfg.RateLimit.UserBurstSize < cfg.RateLimit.UserRequestsPerSecond {
        errs = append(errs, errors.New("RATE_LIMIT_USER_BURST_SIZE should be >= RATE_LIMIT_USER_REQUESTS_PER_SECOND"))
    }

    // Circuit breaker validation
    if cfg.CircuitBreaker.FailureThreshold <= 0 {
        errs = append(errs, errors.New("CIRCUIT_BREAKER_FAILURE_THRESHOLD must be > 0"))
    }
    if cfg.CircuitBreaker.Timeout < 1*time.Second {
        errs = append(errs, errors.New("CIRCUIT_BREAKER_TIMEOUT must be >= 1s"))
    }

    // Graceful shutdown validation
    if cfg.Shutdown.GracePeriod > cfg.Shutdown.MaxTime {
        errs = append(errs, errors.New("SHUTDOWN_GRACE_PERIOD must be <= SHUTDOWN_MAX_TIME"))
    }

    if len(errs) > 0 {
        return fmt.Errorf("configuration validation failed: %v", errs)
    }
    return nil
}
```

---

## Appendix G: Health Check Specifications ⚡ NEW

### Health Check Endpoints

| Endpoint | Purpose | Auth | Timeout | Used By |
|----------|---------|------|---------|---------|
| `GET /health` | Basic liveness | No | 1s | Load balancer, simple checks |
| `GET /health/live` | Liveness probe | No | 1s | Kubernetes liveness probe |
| `GET /health/ready` | Readiness probe | No | 5s | Kubernetes readiness probe |
| `GET /health/detailed` | Full diagnostics | Yes (Admin) | 10s | Internal monitoring |

### Response Schemas

**Basic Health (`/health`, `/health/live`):**

```json
{
    "status": "ok"
}
```

**Readiness (`/health/ready`):**

```json
{
    "status": "healthy",
    "timestamp": "2024-01-15T10:30:00Z",
    "components": {
        "landlord_db": {
            "status": "healthy",
            "latency_ms": 5
        }
    }
}
```

**Detailed (`/health/detailed`):**

```json
{
    "status": "healthy",
    "timestamp": "2024-01-15T10:30:00Z",
    "version": "1.0.0",
    "uptime_seconds": 86400,
    "components": {
        "landlord_db": {
            "status": "healthy",
            "latency_ms": 5,
            "connections": {
                "active": 15,
                "idle": 5,
                "max": 20
            }
        },
        "tenant_pools": {
            "status": "healthy",
            "active_pools": 12,
            "max_pools": 20,
            "total_connections": 36
        },
        "circuit_breakers": {
            "status": "healthy",
            "open_count": 0,
            "half_open_count": 0,
            "details": {
                "tenant_1": "closed",
                "tenant_2": "closed"
            }
        },
        "rate_limiters": {
            "status": "healthy",
            "active_tenant_buckets": 10,
            "active_user_buckets": 150
        },
        "cache_l1": {
            "status": "healthy",
            "entries": 5000,
            "hit_rate_percent": 85.5
        },
        "cache_l2": {
            "status": "healthy",
            "connected": true,
            "latency_ms": 2
        }
    },
    "metrics": {
        "requests_total": 1000000,
        "requests_per_second": 500,
        "error_rate_percent": 0.05,
        "latency_p50_ms": 25,
        "latency_p95_ms": 80,
        "latency_p99_ms": 150
    }
}
```

### Health Check Implementation

```go
// internal/presentation/http/handlers/health.go
func (h *HealthHandler) DetailedHealth(w http.ResponseWriter, r *http.Request) {
    ctx, cancel := context.WithTimeout(r.Context(), 10*time.Second)
    defer cancel()

    response := DetailedHealthResponse{
        Timestamp:  time.Now(),
        Version:    h.version,
        Uptime:     time.Since(h.startTime).Seconds(),
        Components: make(map[string]ComponentHealth),
    }

    allHealthy := true
    checks := []func(context.Context) (string, ComponentHealth){
        h.checkLandlordDB,
        h.checkTenantPools,
        h.checkCircuitBreakers,
        h.checkRateLimiters,
        h.checkCacheL1,
        h.checkCacheL2,
    }

    // Run checks in parallel
    results := make(chan struct {
        name   string
        health ComponentHealth
    }, len(checks))

    for _, check := range checks {
        go func(c func(context.Context) (string, ComponentHealth)) {
            name, health := c(ctx)
            results <- struct {
                name   string
                health ComponentHealth
            }{name, health}
        }(check)
    }

    for i := 0; i < len(checks); i++ {
        result := <-results
        response.Components[result.name] = result.health
        if result.health.Status != "healthy" {
            allHealthy = false
        }
    }

    // Set overall status
    if allHealthy {
        response.Status = "healthy"
        w.WriteHeader(http.StatusOK)
    } else {
        response.Status = "unhealthy"
        w.WriteHeader(http.StatusServiceUnavailable)
    }

    json.NewEncoder(w).Encode(response)
}
```

---

## Appendix H: Troubleshooting Guide ⚡ NEW

### Common Issues and Solutions

#### 1. Connection Pool Exhausted

**Symptoms:**
- Slow responses
- "too many clients" errors
- Timeout errors

**Diagnosis:**
```bash
# Check health endpoint
curl http://localhost:8080/health/detailed | jq '.components.landlord_db'

# Check PostgreSQL connections
psql -c "SELECT count(*) FROM pg_stat_activity;"
```

**Solutions:**
1. Reduce `DB_TENANT_MAX_CONNS` if too many tenants
2. Increase PostgreSQL `max_connections`
3. Deploy PgBouncer for connection multiplexing
4. Check for connection leaks (connections not returned to pool)

#### 2. Rate Limit Blocking Legitimate Users

**Symptoms:**
- Users getting 429 errors during assessment
- Error message: "tenant rate limit exceeded"

**Diagnosis:**
```bash
# Check rate limiter stats
curl http://localhost:8080/health/detailed | jq '.components.rate_limiters'

# Check response headers
curl -I http://localhost:8080/api/v1/assessment/submit
# Look for: X-RateLimit-Tenant-Remaining
```

**Solutions:**
1. Enable assessment mode: `POST /api/v1/tenant/assessment-mode`
2. Switch to `RATE_LIMIT_MODE=hybrid`
3. Increase tenant limit for assessment period

#### 3. Circuit Breaker Stuck Open

**Symptoms:**
- All requests to tenant returning 503
- Error: "circuit breaker is open"

**Diagnosis:**
```bash
# Check circuit breaker status
curl http://localhost:8080/health/detailed | jq '.components.circuit_breakers'
```

**Solutions:**
1. Check tenant database health
2. Wait for timeout (default 30s) to transition to half-open
3. Manual reset via admin API: `POST /api/v1/admin/circuit-breaker/reset/{tenant_id}`
4. Check network connectivity to database

#### 4. High Latency

**Symptoms:**
- Response time > 100ms (p95)
- Slow API responses

**Diagnosis:**
```bash
# Check metrics
curl http://localhost:8080/health/detailed | jq '.metrics'

# Check specific components
curl http://localhost:8080/health/detailed | jq '.components.landlord_db.latency_ms'
```

**Solutions:**
1. Add database indexes for slow queries
2. Enable/check cache hit rates
3. Increase connection pool size (if pool wait time is high)
4. Scale horizontally (add more instances)

#### 5. Memory Issues on Cloud Run

**Symptoms:**
- OOM kills
- Random restarts

**Diagnosis:**
```bash
# Check Cloud Run metrics
gcloud logging read "resource.type=cloud_run_revision AND textPayload:OOM"
```

**Solutions:**
1. Reduce connection pool sizes
2. Reduce cache `CACHE_L1_MAX_ENTRIES`
3. Increase Cloud Run memory limit
4. Check for memory leaks (goroutine leaks)

---

## Appendix I: Quick Decision Matrix ⚡ NEW

### When to Use What

| Scenario | Rate Limit Mode | Connection Pool | Deployment |
|----------|-----------------|-----------------|------------|
| Development | `per_tenant` (1000 req/s) | Direct PostgreSQL, small pools | Local Docker |
| Production (normal) | `hybrid` (500/tenant, 20/user) | PgBouncer recommended | Cloud Run (2-10 instances) |
| Assessment (5K users) | `hybrid` + assessment mode | PgBouncer recommended | Cloud Run (10-30 instances) |
| Assessment (100K users) | `hybrid` + assessment mode | PgBouncer **required** | Cloud Run (100-200 instances) |

### Configuration Presets

```bash
# Quick preset commands

# Development
export RATE_LIMIT_MODE=hybrid
export RATE_LIMIT_TENANT_DEFAULT=1000
export DB_LANDLORD_MAX_CONNS=10
export DB_TENANT_MAX_CONNS=5

# Production Normal
export RATE_LIMIT_MODE=hybrid
export RATE_LIMIT_TENANT_DEFAULT=500
export DB_LANDLORD_MAX_CONNS=30
export DB_TENANT_MAX_CONNS=10

# Assessment Mode (call API)
curl -X POST http://localhost:8080/api/v1/tenant/assessment-mode \
  -H "Content-Type: application/json" \
  -d '{"expected_users": 5000, "duration_hours": 3}'
```

---

**Document Version**: 3.0
**Last Updated**: 2024

**Changelog v3.0:**
- Added Complete Configuration Reference (Appendix F)
- Added Health Check Specifications (Appendix G)
- Added Troubleshooting Guide (Appendix H)
- Added Quick Decision Matrix (Appendix I)
- Added Configuration Validation code
- Added all missing environment variables
- Consolidated all configuration in one place

**Changelog v2.0:**
- Added Massive Assessment Architecture (Appendix E)
- Updated Rate Limiting untuk per-user mode
- Added PgBouncer configuration
- Added Kubernetes HPA configuration
- Added Pre-Assessment Checklist
