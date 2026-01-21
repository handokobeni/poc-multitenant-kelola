-- Schema reference for user_corporate_roles table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE user_corporate_roles (
    id bigint NOT NULL PRIMARY KEY,
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    corporate_id uuid REFERENCES corporates(id) ON DELETE CASCADE,
    role_id character varying(255) NOT NULL REFERENCES roles(id) ON DELETE CASCADE,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
