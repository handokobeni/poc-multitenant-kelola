-- Schema reference for corporates table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE corporates (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    name character varying(255) NOT NULL,
    domain character varying(255) NOT NULL UNIQUE,
    database character varying(255) NOT NULL,
    logo character varying(255),
    logo_typograpy character varying(255),
    logo_icon character varying(255),
    address character varying(255) NOT NULL,
    status boolean DEFAULT true NOT NULL,
    integro_url character varying(255),
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
