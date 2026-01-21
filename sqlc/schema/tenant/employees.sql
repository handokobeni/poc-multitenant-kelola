-- Schema reference for employees table (tenant database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE employees (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    user_id uuid,
    employee_number character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    join_date date,
    email_alias json,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
