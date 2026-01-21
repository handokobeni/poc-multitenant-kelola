-- Schema reference for positions table (tenant database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE positions (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    job_id uuid NOT NULL REFERENCES jobs(id) ON DELETE CASCADE,
    label character varying(255) NOT NULL,
    parent_id uuid REFERENCES positions(id),
    employee_id uuid REFERENCES employees(id),
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
