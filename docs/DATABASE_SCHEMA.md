# Database Schema Analysis

Dokumen ini berisi analisis schema database existing dari aplikasi Laravel yang akan di-rewrite ke Go.

## 1. Overview

Aplikasi menggunakan **Database-per-Tenant** model:
- **Landlord Database**: Menyimpan data global (users, corporates, assessment library)
- **Tenant Databases**: Masing-masing corporate punya database sendiri (employees, positions, scores)

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                           DATABASE ARCHITECTURE                              │
│                                                                              │
│   ┌─────────────────────────────────────────────────────────────────────┐   │
│   │                      LANDLORD DATABASE                               │   │
│   │                                                                      │   │
│   │   ┌──────────────┐  ┌──────────────┐  ┌──────────────────────────┐  │   │
│   │   │    users     │  │  corporates  │  │    Assessment Library    │  │   │
│   │   │              │  │              │  │  - core_behaviors        │  │   │
│   │   │ - id (uuid)  │  │ - id (uuid)  │  │  - library_aspects       │  │   │
│   │   │ - email      │  │ - name       │  │  - library_key_behaviors │  │   │
│   │   │ - password   │  │ - domain     │  │  - group_tasks           │  │   │
│   │   │ - phone      │  │ - database ◄─┼──│  - tasks                 │  │   │
│   │   └──────────────┘  └──────────────┘  │  - lookup_* tables       │  │   │
│   │          │                 │          └──────────────────────────┘  │   │
│   │          │                 │                                         │   │
│   │          ▼                 ▼                                         │   │
│   │   ┌─────────────────────────────┐                                   │   │
│   │   │   user_corporate_roles      │                                   │   │
│   │   │   (user_id, corporate_id,   │                                   │   │
│   │   │    role_id)                 │                                   │   │
│   │   └─────────────────────────────┘                                   │   │
│   └─────────────────────────────────────────────────────────────────────┘   │
│                                                                              │
│                    Database name dari corporates.database                    │
│                                    │                                         │
│           ┌────────────────────────┼────────────────────────┐               │
│           ▼                        ▼                        ▼               │
│   ┌───────────────┐       ┌───────────────┐       ┌───────────────┐        │
│   │  tenant_acme  │       │  tenant_xyz   │       │   demo_db     │        │
│   │               │       │               │       │               │        │
│   │ - employees   │       │ - employees   │       │ - employees   │        │
│   │ - positions   │       │ - positions   │       │ - positions   │        │
│   │ - jobs        │       │ - jobs        │       │ - jobs        │        │
│   │ - aspects     │       │ - aspects     │       │ - aspects     │        │
│   │ - scores      │       │ - scores      │       │ - scores      │        │
│   │ - talent_map  │       │ - talent_map  │       │ - talent_map  │        │
│   └───────────────┘       └───────────────┘       └───────────────┘        │
│                                                                              │
└─────────────────────────────────────────────────────────────────────────────┘
```

---

## 2. Landlord Database Schema

### 2.1 Core Tables

#### `users` - User accounts (global)
```sql
CREATE TABLE public.users (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    email character varying(255) NOT NULL UNIQUE,
    phone character varying(255) NOT NULL,
    password character varying(255) NOT NULL,
    photo character varying(255),
    address character varying(255),
    status boolean DEFAULT true NOT NULL,
    sub character varying(255),              -- OAuth subject ID
    remember_token character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/user/entity.go
type User struct {
    ID            uuid.UUID
    Name          string
    Email         string
    Phone         string
    Password      string    // hashed
    Photo         *string
    Address       *string
    Status        bool
    Sub           *string   // OAuth subject
    RememberToken *string
    CreatedAt     time.Time
    UpdatedAt     time.Time
}
```

---

#### `corporates` - Tenant registry
```sql
CREATE TABLE public.corporates (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    domain character varying(255) NOT NULL UNIQUE,    -- subdomain
    database character varying(255) NOT NULL,         -- tenant database name
    logo character varying(255),
    logo_typograpy character varying(255),
    logo_icon character varying(255),
    address character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    integro_url character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/corporate/entity.go
type Corporate struct {
    ID            uuid.UUID
    Name          string
    Domain        string    // subdomain untuk tenant identification
    Database      string    // nama database tenant
    Logo          *string
    LogoTypograpy *string
    LogoIcon      *string
    Address       string
    Status        bool
    IntegroURL    *string
    CreatedAt     time.Time
    UpdatedAt     time.Time
}
```

---

#### `roles` - Global roles
```sql
CREATE TABLE public.roles (
    id character varying(255) NOT NULL PRIMARY KEY,  -- e.g., 'admin', 'assessor'
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

#### `user_corporate_roles` - User-Corporate-Role mapping (M:N:M)
```sql
CREATE TABLE public.user_corporate_roles (
    id bigint NOT NULL PRIMARY KEY,
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    corporate_id uuid REFERENCES corporates(id) ON DELETE CASCADE,  -- nullable = super admin
    role_id character varying(255) NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/user/entity.go
type UserCorporateRole struct {
    ID          int64
    UserID      uuid.UUID
    CorporateID *uuid.UUID  // nil = super admin (access all)
    RoleID      string
    CreatedAt   time.Time
    UpdatedAt   time.Time
}
```

---

### 2.2 Assessment Library Tables (Landlord)

Tabel-tabel ini menyimpan **template/library** assessment yang digunakan semua tenant.

#### `core_behaviors` - Core behavior definitions
```sql
CREATE TABLE public.core_behaviors (
    id character varying(255) NOT NULL PRIMARY KEY,  -- e.g., 'CB01', 'CB02'
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `library_aspects` - Aspect library (template)
```sql
CREATE TABLE public.library_aspects (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    description text,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `library_key_behaviors` - Key behavior library
```sql
CREATE TABLE public.library_key_behaviors (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    aspect_id uuid NOT NULL REFERENCES library_aspects(id) ON DELETE CASCADE,
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `group_tasks` & `tasks` - Assessment task grouping
```sql
CREATE TABLE public.group_tasks (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    expired_date timestamp(0) DEFAULT '9999-12-31 23:59:59',
    assignment_task_id json,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);

CREATE TABLE public.tasks (
    id character varying(255) NOT NULL PRIMARY KEY,
    group_task_id uuid NOT NULL REFERENCES group_tasks(id) ON DELETE CASCADE,
    name character varying(255),
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

### 2.3 Assignment Tables (Landlord)

#### `assignments` - Assessment assignments
```sql
CREATE TABLE public.assignments (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    corporate_id uuid NOT NULL REFERENCES corporates(id) ON DELETE CASCADE,
    corporate_name character varying(255) NOT NULL,       -- denormalized
    corporate_logo character varying(255),                -- denormalized
    corporate_callback_api character varying(255) NOT NULL,
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_email character varying(255) NOT NULL,           -- denormalized
    user_fullname character varying(255),                 -- denormalized
    tag character varying[] NOT NULL,                     -- PostgreSQL array
    status boolean DEFAULT true NOT NULL,
    count_test character varying(255) NOT NULL,
    tasks character varying[],                            -- PostgreSQL array
    add_info jsonb,                                       -- flexible additional info
    start_date timestamp(0) NOT NULL,
    end_date timestamp(0) NOT NULL,
    random character varying(255) NOT NULL,
    verification boolean DEFAULT false NOT NULL,
    "form_Interaksi" character varying(255) NOT NULL,
    begin_assessment timestamp(0) NOT NULL,
    end_assessment timestamp(0) NOT NULL,
    validation_device character varying(255) NOT NULL,
    validation_time timestamp(0) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/assignment/entity.go
type Assignment struct {
    ID                  uuid.UUID
    CorporateID         uuid.UUID
    CorporateName       string      // denormalized for performance
    CorporateLogo       *string
    CorporateCallbackAPI string
    UserID              uuid.UUID
    UserEmail           string      // denormalized
    UserFullname        *string     // denormalized
    Tags                []string    // PostgreSQL array
    Status              bool
    CountTest           string
    Tasks               []string    // PostgreSQL array
    AddInfo             map[string]interface{}  // JSONB
    StartDate           time.Time
    EndDate             time.Time
    Random              string
    Verification        bool
    FormInteraksi       string
    BeginAssessment     time.Time
    EndAssessment       time.Time
    ValidationDevice    string
    ValidationTime      time.Time
    CreatedAt           time.Time
    UpdatedAt           time.Time
}
```

---

### 2.4 Profile & Score Tables (Landlord)

#### `profile` - User profile data
```sql
CREATE TABLE public.profile (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    birthdate date,
    gender text,
    education text,
    province text,
    city text,
    identity_number text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `profile_cb_score` - Core behavior scores per profile
```sql
CREATE TABLE public.profile_cb_score (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    profile_id uuid NOT NULL REFERENCES profile(id) ON DELETE CASCADE,
    core_behavior_id character varying(255) NOT NULL REFERENCES core_behaviors(id),
    z_score numeric(8,2) NOT NULL,
    score_type character varying(255),  -- 'potensi' atau 'kompetensi'
    accuration_percentage numeric(8,2) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    CONSTRAINT profile_cb_score_type_check CHECK (score_type IN ('potensi', 'kompetensi'))
);
```

---

### 2.5 Lookup Tables (Landlord)

Tabel-tabel konfigurasi untuk talent mapping dan scoring:

| Table | Purpose |
|-------|---------|
| `lookup_aspect_profiencies` | Aspect proficiency levels |
| `lookup_key_behavior_profiencies` | Key behavior proficiency levels |
| `lookup_rumus_skala` | Scoring formula rules |
| `lookup_tmtr_box_bobot` | Talent matrix box weights |
| `lookup_tmtr_box_config` | Talent matrix box configuration |
| `lookup_tmtr_box_options` | Talent matrix box options |
| `lookup_tmtr_box_template` | Talent matrix templates |
| `lookup_tmtr_sumbu_option` | Talent matrix axis options |
| `lookup_tp_communication` | Team profile communication |
| `lookup_tp_conflict_point` | Team profile conflict points |
| `lookup_tp_development_suggestions` | Development suggestions |
| `lookup_tp_individual_character` | Individual character lookup |
| `lookup_tp_leadership_profile` | Leadership profile lookup |
| `lookup_tp_strength_weakness` | Strength/weakness lookup |
| `lookup_tp_working_relation` | Working relation lookup |

---

## 3. Tenant Database Schema

Setiap corporate memiliki database sendiri dengan struktur yang sama.

### 3.1 Core Tenant Tables

#### `employees` - Employee data (tenant-specific)
```sql
CREATE TABLE public.employees (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    user_id uuid,                                    -- FK to landlord.users (via FDW)
    employee_number character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    join_date date,
    email_alias json,                                -- alternative emails
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/employee/entity.go
type Employee struct {
    ID             uuid.UUID
    UserID         *uuid.UUID  // Reference to landlord.users
    EmployeeNumber string
    Status         bool
    JoinDate       *time.Time
    EmailAlias     []string    // from JSON
    CreatedAt      time.Time
    UpdatedAt      time.Time

    // Loaded relations
    User           *User       // from landlord DB
    Position       *Position
    Tags           []EmployeeTag
    AspectScores   []EmployeeAspectScore
}
```

---

#### `jobs` - Job definitions
```sql
CREATE TABLE public.jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    job_desc character varying(255) NOT NULL,
    grade integer NOT NULL,
    chair integer NOT NULL,                          -- number of positions
    status boolean DEFAULT true NOT NULL,
    is_critical boolean DEFAULT false NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

#### `positions` - Organization structure
```sql
CREATE TABLE public.positions (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    job_id uuid NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
    label character varying(255) NOT NULL,
    parent_id uuid REFERENCES positions(id),         -- self-reference for hierarchy
    employee_id uuid REFERENCES employees(id),       -- current holder
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

**Go Entity Mapping:**
```go
// internal/domain/position/entity.go
type Position struct {
    ID         uuid.UUID
    JobID      uuid.UUID
    Label      string
    ParentID   *uuid.UUID   // self-reference
    EmployeeID *uuid.UUID   // current holder
    Status     bool
    CreatedAt  time.Time
    UpdatedAt  time.Time

    // Loaded relations
    Job        *Job
    Parent     *Position
    Children   []Position
    Employee   *Employee
}
```

---

### 3.2 Assessment Configuration (Tenant)

#### `aspects` - Tenant-specific aspects (customized from library)
```sql
CREATE TABLE public.aspects (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    description text,
    status boolean DEFAULT true NOT NULL,
    in_review boolean DEFAULT false,
    review_note jsonb,
    category_aspect_id uuid REFERENCES category_aspect(id),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `key_behaviors` - Tenant-specific key behaviors
```sql
CREATE TABLE public.key_behaviors (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    aspect_id uuid NOT NULL REFERENCES aspects(id) ON DELETE CASCADE,
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    weight double precision,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

### 3.3 Employee Scores (Tenant)

#### `employee_aspect_scores` - Assessment results
```sql
CREATE TABLE public.employee_aspect_scores (
    id bigint NOT NULL PRIMARY KEY,
    employee_id uuid REFERENCES employees(id) ON DELETE CASCADE,
    aspect_id uuid NOT NULL REFERENCES aspects(id) ON DELETE CASCADE,
    score integer,
    z_score numeric(8,2),
    max_scale integer,
    source character varying[],                      -- PostgreSQL array
    score_type character varying(255) DEFAULT 'potensi' NOT NULL,
    aspect_type character varying(255),
    accuration_percentage numeric(8,2),
    assessment_date date,
    expired_date date,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    CONSTRAINT score_type_check CHECK (score_type IN ('potensi', 'kompetensi'))
);
```

**Go Entity Mapping:**
```go
// internal/domain/assessment/entity.go
type EmployeeAspectScore struct {
    ID                  int64
    EmployeeID          *uuid.UUID
    AspectID            uuid.UUID
    Score               *int
    ZScore              *float64
    MaxScale            *int
    Source              []string   // PostgreSQL array
    ScoreType           string     // 'potensi' or 'kompetensi'
    AspectType          *string
    AccurationPercentage *float64
    AssessmentDate      *time.Time
    ExpiredDate         *time.Time
    CreatedAt           time.Time
    UpdatedAt           time.Time
}
```

---

### 3.4 Talent Management (Tenant)

#### `talent_mapping` - Talent mapping results
```sql
CREATE TABLE public.talent_mapping (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    position_id uuid REFERENCES positions(id),
    employee_id uuid NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    is_actual boolean DEFAULT false NOT NULL,
    status boolean NOT NULL,
    value numeric(8,2),
    sumbu_id character varying(255) NOT NULL REFERENCES tmtr_sumbu_option(id),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `talent_mapping_koordinat` - Talent matrix coordinates
```sql
CREATE TABLE public.talent_mapping_koordinat (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    box_config_id character varying(255) NOT NULL REFERENCES talent_mapping_config(id),
    position_id uuid REFERENCES positions(id),
    employee_id uuid NOT NULL REFERENCES employees(id) ON DELETE CASCADE,
    status boolean NOT NULL,
    value_x numeric(8,2),
    value_y numeric(8,2),
    koordinat_x numeric(8,2),
    koordinat_y numeric(8,2),
    sumbu_x character varying(255) NOT NULL REFERENCES tmtr_sumbu_option(id),
    sumbu_y character varying(255) NOT NULL REFERENCES tmtr_sumbu_option(id),
    value_z numeric(8,2),
    radius_z numeric(8,2),
    sumbu_z character varying(255) REFERENCES tmtr_sumbu_option(id),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

### 3.5 IDP (Individual Development Plan) Tables

#### `idp` - Development plans
```sql
CREATE TABLE public.idp (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    employee_id uuid NOT NULL REFERENCES employees(id),
    pic_name character varying(255) NOT NULL,
    pic_email character varying(255) NOT NULL,
    start_date date NOT NULL,
    end_date date NOT NULL,
    notes character varying(255),
    status smallint DEFAULT 1 NOT NULL,
    "createdBy" uuid NOT NULL,
    "updatedBy" uuid NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    deleted_at timestamp(0) without time zone        -- soft delete
);
```

---

### 3.6 Groups & Reports (Tenant)

#### `groups` - Team/group definitions
```sql
CREATE TABLE public.groups (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    type character varying(255) NOT NULL,
    description character varying(255),
    type_id uuid,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `groups_report` - Team analysis reports
```sql
CREATE TABLE public.groups_report (
    id bigint NOT NULL PRIMARY KEY,
    group_id uuid NOT NULL REFERENCES groups(id) ON DELETE CASCADE,
    type_id uuid NOT NULL,
    individual_char text,
    chart_team text,
    char_statis text,
    communication text,
    uraian text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

---

### 3.7 RBAC (Tenant-level)

#### `roles` - Tenant-specific roles
```sql
CREATE TABLE public.roles (
    id character varying(255) NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
```

#### `permissions` - Permission definitions
```sql
CREATE TABLE public.permissions (
    id bigint NOT NULL PRIMARY KEY,
    "group" character varying(255) NOT NULL,
    page character varying(255) NOT NULL,
    name character varying(255) NOT NULL,
    type character varying(255) DEFAULT 'VIEW' NOT NULL,
    description character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone,
    CONSTRAINT type_check CHECK (type IN ('VIEW', 'RESTRICTED VIEW', 'EDIT', 'DELETE', 'CREATE'))
);
```

#### `role_permissions` - Role-permission mapping
```sql
CREATE TABLE public.role_permissions (
    id bigint NOT NULL PRIMARY KEY,
    role_id character varying(255) NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    permission_id integer NOT NULL REFERENCES permissions(id) ON DELETE CASCADE
);
```

---

### 3.8 Extension Tables (Tenant)

Tabel-tabel untuk data eksternal yang di-import:

| Table | Purpose |
|-------|---------|
| `ext_engagement` | Employee engagement scores |
| `ext_kompetensi` | Competency scores |
| `ext_performance` | Performance data |
| `ext_potensi` | Potential scores |
| `ext_medical_checkup` | Medical checkup data |
| `external_data_score` | Generic external scores |

---

### 3.9 Foreign Data Wrapper (FDW) - Laravel Legacy

Sistem Laravel saat ini menggunakan FDW untuk akses data landlord dari tenant DB:

```sql
-- Di tenant database (Laravel)
CREATE FOREIGN TABLE public.profile (
    id uuid,
    birthdate date,
    gender text,
    ...
)
SERVER landlord_server
OPTIONS (
    schema_name 'public',
    table_name 'profile'
);

-- Laravel bisa langsung: SELECT * FROM profile WHERE id = ?
-- Padahal data asli ada di landlord database
```

**Masalah dengan FDW:**
1. **Tight Coupling** - Tenant DB tergantung pada landlord DB connection
2. **Tidak bisa di-cache** - Setiap query langsung ke landlord
3. **Connection pool mixing** - Sulit manage pool terpisah
4. **Debugging kompleks** - Error tidak jelas dari mana asalnya
5. **Performance** - Network hop untuk setiap query

---

### 3.10 Go Replacement: Application-Level Join

Di Go version, FDW **TIDAK digunakan**. Diganti dengan explicit query:

```go
// ═══════════════════════════════════════════════════════════════════════════
// REPLACEMENT STRATEGY: Application-Level Join
// ═══════════════════════════════════════════════════════════════════════════

// internal/application/employee/service.go
type EmployeeService struct {
    tenantRepo   employee.Repository    // Query ke tenant DB
    landlordRepo user.Repository        // Query ke landlord DB
    cache        cache.Service
}

func (s *EmployeeService) GetEmployeeWithProfile(
    ctx context.Context,
    employeeID uuid.UUID,
) (*EmployeeWithProfile, error) {

    // 1. Query dari TENANT DB (via tenant connection pool)
    employee, err := s.tenantRepo.GetByID(ctx, employeeID)
    if err != nil {
        return nil, err
    }

    // 2. Jika perlu profile, query dari LANDLORD DB
    if employee.UserID != nil {
        // Check cache first
        profile, err := s.cache.GetProfile(ctx, *employee.UserID)
        if err == cache.ErrNotFound {
            // Query landlord DB (via landlord connection pool)
            profile, err = s.landlordRepo.GetProfile(ctx, *employee.UserID)
            if err != nil {
                return nil, err
            }
            // Cache for future requests
            s.cache.SetProfile(ctx, profile, 5*time.Minute)
        }
        employee.Profile = profile
    }

    return &EmployeeWithProfile{
        Employee: employee,
        Profile:  profile,
    }, nil
}
```

**Keuntungan Application-Level Join:**

| Aspect | FDW (Laravel) | Application Join (Go) |
|--------|---------------|----------------------|
| Caching | ❌ Tidak bisa | ✅ L1/L2 cache |
| Connection Pool | ❌ Mixed | ✅ Terpisah per DB |
| Debugging | ❌ Kompleks | ✅ Explicit & clear |
| Testing | ❌ Butuh FDW setup | ✅ Easy mock |
| Performance | ❌ Network hop tiap query | ✅ Cached, batched |
| Flexibility | ❌ SQL only | ✅ Business logic |

**Kapan Query Landlord dari Tenant Context:**
1. Get user profile data (birthdate, gender, education)
2. Get user authentication info
3. Get assessment library (aspects, core behaviors)
4. Get lookup/configuration data

---

## 4. Entity Relationship Summary

### 4.1 Landlord Database ERD

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                         LANDLORD DATABASE ERD                                 │
│                                                                               │
│   ┌─────────────┐         ┌─────────────────────┐         ┌─────────────┐   │
│   │   users     │◄────────│ user_corporate_roles │────────►│   roles     │   │
│   │             │         │                     │         │             │   │
│   │ - id (PK)   │         │ - user_id (FK)      │         │ - id (PK)   │   │
│   │ - email     │         │ - corporate_id (FK) │         │ - name      │   │
│   │ - password  │         │ - role_id (FK)      │         │             │   │
│   └──────┬──────┘         └─────────────────────┘         └─────────────┘   │
│          │                          │                                        │
│          │                          ▼                                        │
│          │                ┌─────────────────┐                               │
│          │                │   corporates    │                               │
│          │                │                 │                               │
│          │                │ - id (PK)       │                               │
│          │                │ - name          │                               │
│          │                │ - domain        │◄─── Tenant identifier         │
│          │                │ - database      │◄─── Tenant DB name            │
│          │                └─────────────────┘                               │
│          │                                                                   │
│          ▼                                                                   │
│   ┌─────────────┐         ┌─────────────────┐         ┌─────────────┐      │
│   │  profile    │◄────────│   assignments   │────────►│ group_tasks │      │
│   │             │         │                 │         │             │      │
│   │ - id (PK)   │         │ - corporate_id  │         │ - id (PK)   │      │
│   │ - birthdate │         │ - user_id       │         │ - name      │      │
│   │ - gender    │         │ - tasks[]       │         │             │      │
│   └──────┬──────┘         └─────────────────┘         └──────┬──────┘      │
│          │                                                    │             │
│          ▼                                                    ▼             │
│   ┌─────────────────┐                                 ┌─────────────┐      │
│   │ profile_cb_score│                                 │   tasks     │      │
│   │                 │                                 │             │      │
│   │ - profile_id    │                                 │ - id (PK)   │      │
│   │ - core_behavior │                                 │ - group_id  │      │
│   │ - z_score       │                                 │ - name      │      │
│   └─────────────────┘                                 └─────────────┘      │
│                                                                              │
└──────────────────────────────────────────────────────────────────────────────┘
```

### 4.2 Tenant Database ERD

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                          TENANT DATABASE ERD                                  │
│                                                                               │
│   ┌─────────────┐         ┌─────────────────┐         ┌─────────────┐       │
│   │  employees  │◄────────│    positions    │────────►│    jobs     │       │
│   │             │         │                 │         │             │       │
│   │ - id (PK)   │         │ - id (PK)       │         │ - id (PK)   │       │
│   │ - user_id   │◄─┐      │ - employee_id   │         │ - name      │       │
│   │ - emp_num   │  │      │ - job_id (FK)   │         │ - grade     │       │
│   └──────┬──────┘  │      │ - parent_id     │─┐       │ - is_critical│      │
│          │         │      └─────────────────┘ │       └─────────────┘       │
│          │         │              │           │                              │
│          │         │              └───────────┘ (self-reference)            │
│          │         │                                                         │
│          │         │      ┌─────────────────┐                               │
│          │         └──────│ talent_mapping  │                               │
│          │                │                 │                               │
│          │                │ - employee_id   │                               │
│          │                │ - position_id   │                               │
│          │                │ - value         │                               │
│          │                └─────────────────┘                               │
│          │                                                                   │
│          ▼                                                                   │
│   ┌──────────────────────┐         ┌─────────────────┐                     │
│   │ employee_aspect_scores│────────►│    aspects      │                     │
│   │                      │         │                 │                     │
│   │ - employee_id (FK)   │         │ - id (PK)       │                     │
│   │ - aspect_id (FK)     │         │ - name          │                     │
│   │ - score              │         │ - category_id   │                     │
│   │ - z_score            │         └────────┬────────┘                     │
│   │ - score_type         │                  │                              │
│   └──────────────────────┘                  ▼                              │
│                                     ┌─────────────────┐                     │
│                                     │  key_behaviors  │                     │
│                                     │                 │                     │
│                                     │ - aspect_id (FK)│                     │
│                                     │ - name          │                     │
│                                     │ - weight        │                     │
│                                     └─────────────────┘                     │
│                                                                              │
│   ┌─────────────┐         ┌─────────────────┐         ┌─────────────┐      │
│   │    roles    │◄────────│ role_permissions │────────►│ permissions │      │
│   │             │         │                 │         │             │      │
│   │ - id (PK)   │         │ - role_id (FK)  │         │ - id (PK)   │      │
│   │ - name      │         │ - permission_id │         │ - name      │      │
│   └─────────────┘         └─────────────────┘         │ - type      │      │
│                                                        └─────────────┘      │
│                                                                              │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 5. Go Domain Structure Mapping

```
internal/domain/
├── user/
│   ├── entity.go           # User, UserCorporateRole
│   ├── repository.go       # UserRepository interface
│   └── service.go          # UserDomainService interface
│
├── corporate/
│   ├── entity.go           # Corporate
│   ├── repository.go       # CorporateRepository interface
│   └── service.go
│
├── employee/               # TENANT-SPECIFIC
│   ├── entity.go           # Employee, EmployeeTag
│   ├── repository.go       # EmployeeRepository interface
│   └── service.go
│
├── position/               # TENANT-SPECIFIC
│   ├── entity.go           # Position, Job
│   ├── repository.go
│   └── service.go
│
├── assessment/
│   ├── entity.go           # Assignment, AspectScore, Profile
│   ├── repository.go
│   └── service.go
│
├── talent/                 # TENANT-SPECIFIC
│   ├── entity.go           # TalentMapping, TalentKoordinat
│   ├── repository.go
│   └── service.go
│
└── shared/
    ├── errors.go           # Domain errors
    ├── types.go            # Shared types (UUID, etc)
    └── events.go           # Domain events
```

---

## 6. Implementation Strategy

> **PENTING**: Database sudah ada dan running di production dengan Laravel.
> Tidak perlu SQL migration untuk create table. Strategy ini adalah urutan
> implementasi Go entities, repositories, dan services.

### 6.1 Phase 1: Landlord Tables (Critical)
**Go Implementation Order:**
1. `users` → `domain/user/entity.go`, `UserRepository`
2. `corporates` → `domain/corporate/entity.go`, `CorporateRepository`
3. `roles` → `domain/role/entity.go`
4. `user_corporate_roles` → `domain/user/entity.go` (embedded)

### 6.2 Phase 2: Assessment Library (Landlord)
**Go Implementation Order:**
1. `core_behaviors` → `domain/assessment/entity.go`
2. `library_aspects`, `library_key_behaviors` → `domain/library/entity.go`
3. `group_tasks`, `tasks` → `domain/task/entity.go`
4. `lookup_*` tables → `domain/lookup/entity.go`

### 6.3 Phase 3: Tenant Core
**Go Implementation Order:**
1. `employees` → `domain/employee/entity.go`, `EmployeeRepository`
2. `jobs` → `domain/job/entity.go`, `JobRepository`
3. `positions` → `domain/position/entity.go`, `PositionRepository`
4. `aspects`, `key_behaviors` → `domain/aspect/entity.go`

### 6.4 Phase 4: Tenant Assessment
**Go Implementation Order:**
1. `employee_aspect_scores` → `domain/assessment/entity.go`
2. `talent_mapping` → `domain/talent/entity.go`
3. `talent_mapping_koordinat` → `domain/talent/entity.go`
4. `talent_mapping_config` → `domain/talent/entity.go`

### 6.5 Phase 5: Tenant RBAC & Others
**Go Implementation Order:**
1. `roles`, `permissions`, `role_permissions` → `domain/rbac/entity.go`
2. `groups`, `groups_report` → `domain/group/entity.go`
3. `idp`, `idp_aspect`, `idp_program` → `domain/idp/entity.go`
4. Extension tables (`ext_*`) → `domain/extension/entity.go`

---

## 7. Key Observations & Recommendations

### 7.1 Issues Found

| Issue | Impact | Recommendation |
|-------|--------|----------------|
| Denormalized data in `assignments` | Data inconsistency risk | Keep for read performance, ensure sync |
| FDW usage | Coupling, performance | Replace with application-level joins |
| Mixed ID types (uuid, bigint, varchar) | Inconsistency | Standardize to UUID where possible |
| camelCase columns (`createdBy`) | Go mapping issues | Use snake_case, map in Go |
| PostgreSQL arrays | Complex queries | Keep, use pgx array support |
| JSONB columns | Flexible but untyped | Define Go structs, validate |

### 7.2 Performance Considerations

1. **High-traffic tables** (need indexes review):
   - `employee_aspect_scores` - by employee_id, aspect_id
   - `talent_mapping_koordinat` - by employee_id, box_config_id
   - `positions` - by parent_id (for tree queries)

2. **Large tables** (need pagination):
   - `employees` - can have 100k+ records per tenant
   - `employee_aspect_scores` - multiple scores per employee

3. **Frequent joins**:
   - employees ↔ positions ↔ jobs
   - employees ↔ employee_aspect_scores ↔ aspects

### 7.3 sqlc Query Recommendations

```sql
-- Efficient employee listing with position
-- name: ListEmployeesWithPosition :many
SELECT
    e.id, e.employee_number, e.status,
    p.id as position_id, p.label as position_label,
    j.id as job_id, j.name as job_name, j.grade
FROM employees e
LEFT JOIN positions p ON p.employee_id = e.id
LEFT JOIN jobs j ON p.job_id = j.id
WHERE e.status = true
ORDER BY e.employee_number
LIMIT $1 OFFSET $2;

-- Get employee scores with aspects
-- name: GetEmployeeScores :many
SELECT
    eas.id, eas.score, eas.z_score, eas.score_type,
    a.id as aspect_id, a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.employee_id = $1
ORDER BY a.name;
```

---

**Document Version**: 1.0
**Generated**: 2024
**Source**: landlord.dump, demo_db.dump
