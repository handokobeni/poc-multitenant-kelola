-- Queries for aspects table (tenant database)

-- name: GetAspectByID :one
SELECT id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at
FROM aspects
WHERE id = $1;

-- name: ListAspects :many
SELECT id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at
FROM aspects
WHERE status = true
ORDER BY name
LIMIT $1 OFFSET $2;

-- name: ListAllAspects :many
SELECT id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at
FROM aspects
ORDER BY name
LIMIT $1 OFFSET $2;

-- name: CountAspects :one
SELECT COUNT(*) as count
FROM aspects
WHERE status = true;

-- name: GetAspectsByCategory :many
SELECT id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at
FROM aspects
WHERE category_aspect_id = $1 AND status = true
ORDER BY name;

-- name: CreateAspect :one
INSERT INTO aspects (name, description, status, in_review, review_note, category_aspect_id)
VALUES ($1, $2, $3, $4, $5, $6)
RETURNING id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at;

-- name: UpdateAspect :exec
UPDATE aspects
SET name = $2, description = $3, in_review = $4, review_note = $5, category_aspect_id = $6, updated_at = NOW()
WHERE id = $1;

-- name: UpdateAspectStatus :exec
UPDATE aspects
SET status = $2, updated_at = NOW()
WHERE id = $1;

-- name: GetAspectsByIDs :many
SELECT id, name, description, status, in_review, review_note, category_aspect_id, created_at, updated_at
FROM aspects
WHERE id = ANY($1::uuid[]);
