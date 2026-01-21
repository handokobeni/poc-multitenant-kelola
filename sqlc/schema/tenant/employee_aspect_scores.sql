-- Schema reference for employee_aspect_scores table (tenant database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE employee_aspect_scores (
    id bigint NOT NULL PRIMARY KEY,
    employee_id uuid REFERENCES employees(id) ON DELETE CASCADE,
    aspect_id uuid NOT NULL REFERENCES aspects(id) ON DELETE CASCADE,
    score integer,
    z_score numeric(8,2),
    max_scale integer,
    source character varying[],
    score_type character varying(255) DEFAULT 'potensi' NOT NULL,
    aspect_type character varying(255),
    accuration_percentage numeric(8,2),
    assessment_date date,
    expired_date date,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
