-- Queries for user_corporate_roles table (landlord database)

-- name: GetUserCorporateRoles :many
SELECT ucr.id, ucr.user_id, ucr.corporate_id, ucr.role_id, r.name as role_name, ucr.created_at, ucr.updated_at
FROM user_corporate_roles ucr
JOIN roles r ON ucr.role_id = r.id
WHERE ucr.user_id = $1;

-- name: GetUserRolesForCorporate :many
SELECT ucr.id, ucr.user_id, ucr.corporate_id, ucr.role_id, r.name as role_name, ucr.created_at, ucr.updated_at
FROM user_corporate_roles ucr
JOIN roles r ON ucr.role_id = r.id
WHERE ucr.user_id = $1 AND (ucr.corporate_id = $2 OR ucr.corporate_id IS NULL);

-- name: UserHasAccessToCorporate :one
SELECT EXISTS(
    SELECT 1 FROM user_corporate_roles
    WHERE user_id = $1 AND (corporate_id = $2 OR corporate_id IS NULL)
) as has_access;

-- name: GetCorporateUsers :many
SELECT ucr.id, ucr.user_id, ucr.corporate_id, ucr.role_id, r.name as role_name,
       u.name as user_name, u.email as user_email
FROM user_corporate_roles ucr
JOIN roles r ON ucr.role_id = r.id
JOIN users u ON ucr.user_id = u.id
WHERE ucr.corporate_id = $1
ORDER BY u.name
LIMIT $2 OFFSET $3;

-- name: CreateUserCorporateRole :one
INSERT INTO user_corporate_roles (user_id, corporate_id, role_id)
VALUES ($1, $2, $3)
RETURNING id, user_id, corporate_id, role_id, created_at, updated_at;

-- name: DeleteUserCorporateRole :exec
DELETE FROM user_corporate_roles
WHERE id = $1;

-- name: DeleteUserCorporateRolesByUser :exec
DELETE FROM user_corporate_roles
WHERE user_id = $1 AND corporate_id = $2;
