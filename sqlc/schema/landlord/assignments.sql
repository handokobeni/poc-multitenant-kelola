-- Schema reference for assignments table (landlord database)
-- This file is used by sqlc for type generation, NOT for creating tables

CREATE TABLE assignments (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    corporate_id uuid NOT NULL REFERENCES corporates(id) ON DELETE CASCADE,
    corporate_name character varying(255) NOT NULL,
    corporate_logo character varying(255),
    corporate_callback_api character varying(255) NOT NULL,
    user_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
    user_email character varying(255) NOT NULL,
    user_fullname character varying(255),
    tag character varying[] NOT NULL,
    status boolean DEFAULT true NOT NULL,
    count_test character varying(255) NOT NULL,
    tasks character varying[],
    add_info jsonb,
    start_date timestamp(0) NOT NULL,
    end_date timestamp(0) NOT NULL,
    random character varying(255) NOT NULL,
    verification boolean DEFAULT false NOT NULL,
    form_interaksi character varying(255) NOT NULL,
    begin_assessment timestamp(0) NOT NULL,
    end_assessment timestamp(0) NOT NULL,
    validation_device character varying(255) NOT NULL,
    validation_time timestamp(0) NOT NULL,
    created_at timestamp(0) without time zone,
    updated_at timestamp(0) without time zone
);
