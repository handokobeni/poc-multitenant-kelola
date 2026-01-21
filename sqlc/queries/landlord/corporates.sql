-- Queries for corporates table (landlord database)

-- name: GetCorporateByID :one
SELECT id, name, domain, database, logo, logo_typograpy, logo_icon, address, status, integro_url, created_at, updated_at
FROM corporates
WHERE id = $1;

-- name: GetCorporateByDomain :one
SELECT id, name, domain, database, logo, logo_typograpy, logo_icon, address, status, integro_url, created_at, updated_at
FROM corporates
WHERE domain = $1 AND status = true;

-- name: ListCorporates :many
SELECT id, name, domain, database, logo, address, status, created_at, updated_at
FROM corporates
WHERE status = true
ORDER BY name
LIMIT $1 OFFSET $2;

-- name: CountCorporates :one
SELECT COUNT(*) as count
FROM corporates
WHERE status = true;

-- name: GetCorporateDatabaseName :one
SELECT database
FROM corporates
WHERE id = $1 AND status = true;

-- name: ExistsCorporateByDomain :one
SELECT EXISTS(SELECT 1 FROM corporates WHERE domain = $1) as exists;

-- name: CreateCorporate :one
INSERT INTO corporates (name, domain, database, logo, logo_typograpy, logo_icon, address, status, integro_url)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
RETURNING id, name, domain, database, logo, logo_typograpy, logo_icon, address, status, integro_url, created_at, updated_at;

-- name: UpdateCorporate :exec
UPDATE corporates
SET name = $2, logo = $3, logo_typograpy = $4, logo_icon = $5, address = $6, integro_url = $7, updated_at = NOW()
WHERE id = $1;

-- name: UpdateCorporateStatus :exec
UPDATE corporates
SET status = $2, updated_at = NOW()
WHERE id = $1;
