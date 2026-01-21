-- Queries for positions table (tenant database)

-- name: GetPositionByID :one
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.id = $1;

-- name: ListPositions :many
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.status = true
ORDER BY j.grade, p.label
LIMIT $1 OFFSET $2;

-- name: CountPositions :one
SELECT COUNT(*) as count
FROM positions
WHERE status = true;

-- name: GetPositionsByParent :many
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.parent_id = $1 AND p.status = true
ORDER BY p.label;

-- name: GetRootPositions :many
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.parent_id IS NULL AND p.status = true
ORDER BY j.grade, p.label;

-- name: GetPositionByEmployee :one
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.employee_id = $1 AND p.status = true;

-- name: GetVacantPositions :many
SELECT p.id, p.job_id, p.label, p.parent_id, p.employee_id, p.status, p.created_at, p.updated_at,
       j.name as job_name, j.grade as job_grade, j.is_critical as job_is_critical
FROM positions p
JOIN jobs j ON p.job_id = j.id
WHERE p.employee_id IS NULL AND p.status = true
ORDER BY j.grade, p.label
LIMIT $1 OFFSET $2;

-- name: CreatePosition :one
INSERT INTO positions (job_id, label, parent_id, employee_id, status)
VALUES ($1, $2, $3, $4, $5)
RETURNING id, job_id, label, parent_id, employee_id, status, created_at, updated_at;

-- name: UpdatePosition :exec
UPDATE positions
SET label = $2, parent_id = $3, employee_id = $4, updated_at = NOW()
WHERE id = $1;

-- name: UpdatePositionStatus :exec
UPDATE positions
SET status = $2, updated_at = NOW()
WHERE id = $1;

-- name: AssignEmployeeToPosition :exec
UPDATE positions
SET employee_id = $2, updated_at = NOW()
WHERE id = $1;

-- name: UnassignEmployeeFromPosition :exec
UPDATE positions
SET employee_id = NULL, updated_at = NOW()
WHERE id = $1;
