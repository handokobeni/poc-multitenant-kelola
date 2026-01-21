-- Queries for employee_aspect_scores table (tenant database)

-- name: GetEmployeeScoreByID :one
SELECT eas.id, eas.employee_id, eas.aspect_id, eas.score, eas.z_score,
       eas.max_scale, eas.source, eas.score_type, eas.aspect_type,
       eas.accuration_percentage, eas.assessment_date, eas.expired_date,
       eas.created_at, eas.updated_at,
       a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.id = $1;

-- name: GetEmployeeScores :many
SELECT eas.id, eas.employee_id, eas.aspect_id, eas.score, eas.z_score,
       eas.max_scale, eas.source, eas.score_type, eas.aspect_type,
       eas.accuration_percentage, eas.assessment_date, eas.expired_date,
       eas.created_at, eas.updated_at,
       a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.employee_id = $1
ORDER BY a.name;

-- name: GetEmployeeScoresByType :many
SELECT eas.id, eas.employee_id, eas.aspect_id, eas.score, eas.z_score,
       eas.max_scale, eas.source, eas.score_type, eas.aspect_type,
       eas.accuration_percentage, eas.assessment_date, eas.expired_date,
       eas.created_at, eas.updated_at,
       a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.employee_id = $1 AND eas.score_type = $2
ORDER BY a.name;

-- name: GetLatestEmployeeScores :many
SELECT DISTINCT ON (eas.aspect_id)
       eas.id, eas.employee_id, eas.aspect_id, eas.score, eas.z_score,
       eas.max_scale, eas.source, eas.score_type, eas.aspect_type,
       eas.accuration_percentage, eas.assessment_date, eas.expired_date,
       eas.created_at, eas.updated_at,
       a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.employee_id = $1 AND eas.score_type = $2
ORDER BY eas.aspect_id, eas.assessment_date DESC NULLS LAST;

-- name: CreateEmployeeScore :one
INSERT INTO employee_aspect_scores (
    employee_id, aspect_id, score, z_score, max_scale, source,
    score_type, aspect_type, accuration_percentage, assessment_date, expired_date
)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
RETURNING id, employee_id, aspect_id, score, z_score, max_scale, source,
          score_type, aspect_type, accuration_percentage, assessment_date, expired_date,
          created_at, updated_at;

-- name: UpdateEmployeeScore :exec
UPDATE employee_aspect_scores
SET score = $2, z_score = $3, max_scale = $4, source = $5, accuration_percentage = $6,
    assessment_date = $7, expired_date = $8, updated_at = NOW()
WHERE id = $1;

-- name: DeleteEmployeeScore :exec
DELETE FROM employee_aspect_scores
WHERE id = $1;

-- name: DeleteEmployeeScoresByEmployee :exec
DELETE FROM employee_aspect_scores
WHERE employee_id = $1;

-- name: CountEmployeeScores :one
SELECT COUNT(*) as count
FROM employee_aspect_scores
WHERE employee_id = $1;

-- name: GetExpiredScores :many
SELECT eas.id, eas.employee_id, eas.aspect_id, eas.score, eas.z_score,
       eas.max_scale, eas.source, eas.score_type, eas.aspect_type,
       eas.accuration_percentage, eas.assessment_date, eas.expired_date,
       eas.created_at, eas.updated_at,
       a.name as aspect_name
FROM employee_aspect_scores eas
JOIN aspects a ON eas.aspect_id = a.id
WHERE eas.expired_date < CURRENT_DATE
ORDER BY eas.expired_date
LIMIT $1 OFFSET $2;
