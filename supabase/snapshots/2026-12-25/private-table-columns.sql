-- Reference snapshot: 2 tables, 7 columns. Constraints and privileges not included.
CREATE SCHEMA IF NOT EXISTS private;
CREATE TABLE private.asset_visibility (
  object_id uuid NOT NULL,
  bucket_id text NOT NULL,
  object_name text NOT NULL,
  is_public boolean NOT NULL DEFAULT false,
  updated_at timestamp with time zone NOT NULL DEFAULT now()
);
CREATE TABLE private.platform_admins (
  user_id uuid NOT NULL,
  created_at timestamp with time zone NOT NULL DEFAULT now()
);
