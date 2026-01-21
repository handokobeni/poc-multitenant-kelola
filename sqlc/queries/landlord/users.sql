-- Queries for users table (landlord database)

-- name: GetUserByID :one
SELECT id, name, email, phone, password, photo, address, status, sub, created_at, updated_at
FROM users
WHERE id = $1;

-- name: GetUserByEmail :one
SELECT id, name, email, phone, password, photo, address, status, sub, created_at, updated_at
FROM users
WHERE email = $1;

-- name: ListUsers :many
SELECT id, name, email, phone, photo, address, status, created_at, updated_at
FROM users
WHERE status = true
ORDER BY created_at DESC
LIMIT $1 OFFSET $2;

-- name: CountUsers :one
SELECT COUNT(*) as count
FROM users
WHERE status = true;

-- name: CreateUser :one
INSERT INTO users (name, email, phone, password, photo, address, status, sub)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
RETURNING id, name, email, phone, password, photo, address, status, sub, created_at, updated_at;

-- name: UpdateUser :exec
UPDATE users
SET name = $2, phone = $3, photo = $4, address = $5, updated_at = NOW()
WHERE id = $1;

-- name: UpdateUserStatus :exec
UPDATE users
SET status = $2, updated_at = NOW()
WHERE id = $1;

-- name: ExistsUserByEmail :one
SELECT EXISTS(SELECT 1 FROM users WHERE email = $1) as exists;

-- name: GetUsersByIDs :many
SELECT id, name, email, phone, photo, address, status, created_at, updated_at
FROM users
WHERE id = ANY($1::uuid[]);
