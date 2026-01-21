-- Queries for profile table (landlord database)

-- name: GetProfileByID :one
SELECT id, birthdate, gender, education, province, city, identity_number, created_at, updated_at
FROM profile
WHERE id = $1;

-- name: CreateProfile :one
INSERT INTO profile (id, birthdate, gender, education, province, city, identity_number)
VALUES ($1, $2, $3, $4, $5, $6, $7)
RETURNING id, birthdate, gender, education, province, city, identity_number, created_at, updated_at;

-- name: UpdateProfile :exec
UPDATE profile
SET birthdate = $2, gender = $3, education = $4, province = $5, city = $6, identity_number = $7, updated_at = NOW()
WHERE id = $1;

-- name: GetProfilesByIDs :many
SELECT id, birthdate, gender, education, province, city, identity_number, created_at, updated_at
FROM profile
WHERE id = ANY($1::uuid[]);
