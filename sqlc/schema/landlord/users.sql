-- Schema reference for users table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE users (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    email character varying(255) NOT NULL UNIQUE,
    phone character varying(255) NOT NULL,
    password character varying(255) NOT NULL,
    photo character varying(255),
    address character varying(255),
    status boolean DEFAULT true NOT NULL,
    sub character varying(255),
    remember_token character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
