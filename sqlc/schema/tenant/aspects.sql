-- Schema reference for aspects table (tenant database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE aspects (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    description text,
    status boolean DEFAULT true NOT NULL,
    in_review boolean DEFAULT false,
    review_note jsonb,
    category_aspect_id uuid,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
