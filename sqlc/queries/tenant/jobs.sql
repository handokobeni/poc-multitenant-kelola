-- Queries for jobs table (tenant database)

-- name: GetJobByID :one
SELECT id, name, job_desc, grade, chair, status, is_critical, created_at, updated_at
FROM jobs
WHERE id = $1;

-- name: ListJobs :many
SELECT id, name, job_desc, grade, chair, status, is_critical, created_at, updated_at
FROM jobs
WHERE status = true
ORDER BY grade, name
LIMIT $1 OFFSET $2;

-- name: ListAllJobs :many
SELECT id, name, job_desc, grade, chair, status, is_critical, created_at, updated_at
FROM jobs
ORDER BY grade, name
LIMIT $1 OFFSET $2;

-- name: CountJobs :one
SELECT COUNT(*) as count
FROM jobs
WHERE status = true;

-- name: CreateJob :one
INSERT INTO jobs (name, job_desc, grade, chair, status, is_critical)
VALUES ($1, $2, $3, $4, $5, $6)
RETURNING id, name, job_desc, grade, chair, status, is_critical, created_at, updated_at;

-- name: UpdateJob :exec
UPDATE jobs
SET name = $2, job_desc = $3, grade = $4, chair = $5, is_critical = $6, updated_at = NOW()
WHERE id = $1;

-- name: UpdateJobStatus :exec
UPDATE jobs
SET status = $2, updated_at = NOW()
WHERE id = $1;

-- name: GetCriticalJobs :many
SELECT id, name, job_desc, grade, chair, status, is_critical, created_at, updated_at
FROM jobs
WHERE is_critical = true AND status = true
ORDER BY grade, name;
