-- Schema reference for jobs table (tenant database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE jobs (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    job_desc character varying(255) NOT NULL,
    grade integer NOT NULL,
    chair integer NOT NULL,
    status boolean DEFAULT true NOT NULL,
    is_critical boolean DEFAULT false NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
