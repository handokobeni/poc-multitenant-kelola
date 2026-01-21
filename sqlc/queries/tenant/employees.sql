-- Queries for employees table (tenant database)

-- name: GetEmployeeByID :one
SELECT id, user_id, employee_number, status, join_date, email_alias, created_at, updated_at
FROM employees
WHERE id = $1;

-- name: GetEmployeeByUserID :one
SELECT id, user_id, employee_number, status, join_date, email_alias, created_at, updated_at
FROM employees
WHERE user_id = $1;

-- name: GetEmployeeByEmployeeNumber :one
SELECT id, user_id, employee_number, status, join_date, email_alias, created_at, updated_at
FROM employees
WHERE employee_number = $1;

-- name: ListEmployees :many
SELECT id, user_id, employee_number, status, join_date, created_at, updated_at
FROM employees
WHERE status = true
ORDER BY employee_number
LIMIT $1 OFFSET $2;

-- name: ListAllEmployees :many
SELECT id, user_id, employee_number, status, join_date, created_at, updated_at
FROM employees
ORDER BY employee_number
LIMIT $1 OFFSET $2;

-- name: CountEmployees :one
SELECT COUNT(*) as count
FROM employees
WHERE status = true;

-- name: CreateEmployee :one
INSERT INTO employees (user_id, employee_number, status, join_date, email_alias)
VALUES ($1, $2, $3, $4, $5)
RETURNING id, user_id, employee_number, status, join_date, email_alias, created_at, updated_at;

-- name: UpdateEmployee :exec
UPDATE employees
SET employee_number = $2, status = $3, join_date = $4, email_alias = $5, updated_at = NOW()
WHERE id = $1;

-- name: UpdateEmployeeStatus :exec
UPDATE employees
SET status = $2, updated_at = NOW()
WHERE id = $1;

-- name: GetEmployeesByIDs :many
SELECT id, user_id, employee_number, status, join_date, email_alias, created_at, updated_at
FROM employees
WHERE id = ANY($1::uuid[]);

-- name: ExistsEmployeeByEmployeeNumber :one
SELECT EXISTS(SELECT 1 FROM employees WHERE employee_number = $1) as exists;
