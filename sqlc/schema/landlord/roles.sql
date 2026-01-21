-- Schema reference for roles table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE roles (
    id character varying(255) NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
