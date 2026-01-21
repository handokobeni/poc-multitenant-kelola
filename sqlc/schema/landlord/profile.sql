-- Schema reference for profile table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE profile (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    birthdate date,
    gender text,
    education text,
    province text,
    city text,
    identity_number text,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
