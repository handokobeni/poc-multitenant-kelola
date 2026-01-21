# Implementation Guide

## 1. Development Workflow

### 1.1 Setup Development Environment

```bash
# 1. Install Go 1.25+
go version

# 2. Install sqlc
go install github.com/sqlc-dev/sqlc/cmd/sqlc@latest

# 3. Install golangci-lint
go install github.com/golangci/golangci-lint/cmd/golangci-lint@latest

# 4. Install Ginkgo (for BDD)
go install github.com/onsi/ginkgo/v2/ginkgo@latest

# 5. Clone repository
git clone <repo-url>
cd go-multitenant

# 6. Install dependencies
go mod download

# 7. Setup environment
cp .env.example .env
# Edit .env with your configuration
```

### 1.2 Daily Workflow

```bash
# 1. Pull latest changes
git pull origin main

# 2. Create feature branch
git checkout -b feature/tenant-management

# 3. Write tests first (TDD)
# Write test → Run test (fail) → Write code → Run test (pass)

# 4. Run linter
make lint

# 5. Run tests
make test

# 6. Generate sqlc code (if SQL changed)
make sqlc-generate

# 7. Commit changes
git add .
git commit -m "feat: implement tenant creation"

# 8. Push and create PR
git push origin feature/tenant-management
```

## 2. TDD Workflow

### 2.1 Red-Green-Refactor Cycle

1. **Red**: Write failing test
2. **Green**: Write minimal code to pass
3. **Refactor**: Improve code while keeping tests green

### 2.2 Example: Creating Tenant Entity

#### Step 1: Write Test (Red)

```go
// domain/tenant/entity_test.go
func TestTenant_Activate(t *testing.T) {
    t.Run("successful activation", func(t *testing.T) {
        tenant := &Tenant{
            IsActive: false,
        }
        
        err := tenant.Activate()
        
        assert.NoError(t, err)
        assert.True(t, tenant.IsActive)
    })
    
    t.Run("already active", func(t *testing.T) {
        tenant := &Tenant{
            IsActive: true,
        }
        
        err := tenant.Activate()
        
        assert.Error(t, err)
        assert.Equal(t, "tenant is already active", err.Error())
    })
}
```

#### Step 2: Write Code (Green)

```go
// domain/tenant/entity.go
func (t *Tenant) Activate() error {
    if t.IsActive {
        return errors.New("tenant is already active")
    }
    
    t.IsActive = true
    t.UpdateTimestamp()
    return nil
}
```

#### Step 3: Refactor

```go
// Add domain event
func (t *Tenant) Activate() error {
    if t.IsActive {
        return errors.New("tenant is already active")
    }
    
    t.IsActive = true
    t.UpdateTimestamp()
    t.AddDomainEvent(NewTenantActivatedEvent(t.UUID))
    return nil
}
```

## 3. BDD Workflow

### 3.1 Write Feature File

```gherkin
# features/tenant.feature
Feature: Tenant Management
  As a system administrator
  I want to manage tenants
  So that I can organize users by organization

  Scenario: Create a new tenant
    Given I am authenticated as admin
    When I create a tenant with:
      | name      | subdomain | domain          |
      | Acme Corp | acme      | acme.example.com |
    Then the tenant should be created
    And the tenant should have UUID
    And the tenant should be active

  Scenario: Create tenant with duplicate subdomain
    Given a tenant with subdomain "acme" exists
    When I create a tenant with subdomain "acme"
    Then I should get error "subdomain already exists"
```

### 3.2 Implement Step Definitions

```go
// features/tenant_test.go
var _ = Describe("Tenant Management", func() {
    var (
        app *Application
        ctx context.Context
    )
    
    BeforeEach(func() {
        app = setupTestApp()
        ctx = context.Background()
    })
    
    AfterEach(func() {
        cleanupTestApp(app)
    })
    
    Describe("Creating a tenant", func() {
        It("should create tenant successfully", func() {
            dto := CreateTenantDTO{
                Name:      "Acme Corp",
                Subdomain: "acme",
                Domain:    "acme.example.com",
            }
            
            result, err := app.TenantService.CreateTenant(ctx, dto)
            
            Expect(err).NotTo(HaveOccurred())
            Expect(result.UUID).NotTo(BeEmpty())
            Expect(result.IsActive).To(BeTrue())
        })
    })
})
```

## 4. Code Organization

### 4.1 Package Naming

- **Lowercase**: Package names lowercase
- **Single word**: Prefer single word
- **Clear purpose**: Name reflects purpose

```go
// ✅ Good
package tenant
package user
package repository

// ❌ Bad
package tenantManagement
package userService
```

### 4.2 File Naming

- **Snake case**: Use snake_case for files
- **Descriptive**: Name reflects content

```
entity.go
value_object.go
repository.go
```

### 4.3 Function Naming

- **Verb**: Functions are verbs
- **Clear**: Name is clear about what it does

```go
// ✅ Good
func CreateTenant(...)
func FindByID(...)
func Activate(...)

// ❌ Bad
func Tenant(...)
func Get(...)
func Do(...)
```

## 5. Error Handling

### 5.1 Error Wrapping

```go
// ✅ Good: Wrap errors with context
func (r *repository) FindByID(ctx context.Context, id uint) (*Tenant, error) {
    tenant, err := r.q.GetTenantByID(ctx, int64(id))
    if err != nil {
        return nil, fmt.Errorf("get tenant by id %d: %w", id, err)
    }
    return tenant, nil
}

// ❌ Bad: Lose error context
func (r *repository) FindByID(ctx context.Context, id uint) (*Tenant, error) {
    tenant, err := r.q.GetTenantByID(ctx, int64(id))
    if err != nil {
        return nil, err
    }
    return tenant, nil
}
```

### 5.2 Error Checking

```go
// ✅ Good: Always check errors
result, err := doSomething()
if err != nil {
    return fmt.Errorf("do something: %w", err)
}

// ❌ Bad: Ignore errors
result, _ := doSomething()
```

## 6. Testing Best Practices

### 6.1 Test Structure

```go
func TestFunctionName(t *testing.T) {
    // Arrange
    setup := createTestSetup()
    defer cleanup(setup)
    
    tests := []struct {
        name    string
        input   InputType
        want    OutputType
        wantErr bool
    }{
        {
            name:    "success case",
            input:   validInput,
            want:    expectedOutput,
            wantErr: false,
        },
        {
            name:    "error case",
            input:   invalidInput,
            want:    zeroValue,
            wantErr: true,
        },
    }
    
    // Act & Assert
    for _, tt := range tests {
        t.Run(tt.name, func(t *testing.T) {
            got, err := FunctionUnderTest(tt.input)
            
            if (err != nil) != tt.wantErr {
                t.Errorf("FunctionUnderTest() error = %v, wantErr %v", err, tt.wantErr)
                return
            }
            
            if !reflect.DeepEqual(got, tt.want) {
                t.Errorf("FunctionUnderTest() = %v, want %v", got, tt.want)
            }
        })
    }
}
```

### 6.2 Test Helpers

```go
// testhelpers.go
func createTestTenant() *Tenant {
    return &Tenant{
        ID:       1,
        UUID:     "test-uuid",
        Name:     "Test Tenant",
        Subdomain: mustNewSubdomain("test"),
        IsActive: true,
    }
}

func mustNewSubdomain(value string) Subdomain {
    s, err := NewSubdomain(value)
    if err != nil {
        panic(err)
    }
    return *s
}
```

## 7. SQL Query Best Practices

### 7.1 Query Naming

```sql
-- ✅ Good: Clear naming
-- name: GetTenantByID :one
-- name: ListActiveTenants :many
-- name: CountTenantsByStatus :one

-- ❌ Bad: Unclear naming
-- name: GetTenant :one
-- name: List :many
```

### 7.2 Query Optimization

```sql
-- ✅ Good: Use indexes, limit results
-- name: ListTenants :many
SELECT id, uuid, name, subdomain, domain, is_active, created_at, updated_at
FROM tenants
WHERE deleted_at IS NULL
ORDER BY created_at DESC
LIMIT $1 OFFSET $2;

-- ❌ Bad: No limit, no index usage
-- name: GetAllTenants :many
SELECT * FROM tenants;
```

## 8. Code Review Checklist

### 8.1 Functionality
- [ ] Code implements requirements correctly
- [ ] Edge cases are handled
- [ ] Error handling is proper
- [ ] No hardcoded values

### 8.2 Code Quality
- [ ] Follows Go conventions
- [ ] No linter errors
- [ ] Tests are written
- [ ] Tests pass
- [ ] Code is readable

### 8.3 Performance
- [ ] No N+1 queries
- [ ] Proper indexing
- [ ] Efficient algorithms
- [ ] No memory leaks

### 8.4 Security
- [ ] Input validation
- [ ] SQL injection prevention
- [ ] Authentication/Authorization
- [ ] No sensitive data in logs

## 9. Common Patterns

### 9.1 Repository Pattern

```go
// Interface in domain layer
type TenantRepository interface {
    Save(ctx context.Context, tenant *Tenant) error
    FindByID(ctx context.Context, id uint) (*Tenant, error)
}

// Implementation in infrastructure layer
type postgresTenantRepository struct {
    q *queries.Queries
}

func NewTenantRepository(q *queries.Queries) TenantRepository {
    return &postgresTenantRepository{q: q}
}
```

### 9.2 Use Case Pattern

```go
// Application layer
type CreateTenantHandler struct {
    repo        TenantRepository
    domainSvc   TenantDomainService
    eventBus    EventBus
}

func (h *CreateTenantHandler) Handle(ctx context.Context, cmd CreateTenantCommand) (*TenantDTO, error) {
    // 1. Validate
    if err := h.domainSvc.ValidateSubdomainUniqueness(ctx, cmd.Subdomain); err != nil {
        return nil, err
    }
    
    // 2. Create entity
    tenant, err := NewTenant(cmd.Name, cmd.Subdomain, cmd.Domain)
    if err != nil {
        return nil, err
    }
    
    // 3. Save
    if err := h.repo.Save(ctx, tenant); err != nil {
        return nil, err
    }
    
    // 4. Publish events
    for _, event := range tenant.GetDomainEvents() {
        _ = h.eventBus.Publish(ctx, event)
    }
    
    // 5. Return DTO
    return toDTO(tenant), nil
}
```

### 9.3 Middleware Pattern

```go
// Middleware function
func TenantMiddleware(repo TenantRepository) func(http.Handler) http.Handler {
    return func(next http.Handler) http.Handler {
        return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
            // Extract tenant from request
            tenantID := extractTenantID(r)
            
            // Validate tenant
            tenant, err := repo.FindByID(r.Context(), tenantID)
            if err != nil {
                http.Error(w, "tenant not found", http.StatusNotFound)
                return
            }
            
            // Add to context
            ctx := context.WithValue(r.Context(), tenantKey, tenant)
            next.ServeHTTP(w, r.WithContext(ctx))
        })
    }
}
```

## 10. Troubleshooting

### 10.1 Common Issues

#### Issue: sqlc not generating code
**Solution**: 
```bash
# Check sqlc.yaml configuration
# Ensure SQL files are in correct location
# Run: sqlc generate
```

#### Issue: Tests failing
**Solution**:
```bash
# Check test database connection
# Ensure test data is properly set up
# Run: go test -v ./...
```

#### Issue: Linter errors
**Solution**:
```bash
# Run: golangci-lint run
# Fix errors or add nolint comments (with justification)
```

---

**Document Version**: 1.0  
**Last Updated**: 2024
