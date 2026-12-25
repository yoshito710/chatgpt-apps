-- Reference snapshot only: 44 columns from information_schema.columns.
-- Constraints, indexes, grants, triggers and RLS are not included. Do not deploy as-is.

CREATE TABLE public.app_data (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  app_id uuid NOT NULL,
  category text NOT NULL,
  data_key text NOT NULL,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.app_members (
  app_id uuid NOT NULL,
  user_id uuid NOT NULL,
  role text NOT NULL DEFAULT 'member'::text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.apps (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  slug text NOT NULL,
  name text NOT NULL,
  description text,
  created_at timestamptz NOT NULL DEFAULT now(),
  require_login boolean NOT NULL DEFAULT true,
  allow_signup boolean NOT NULL DEFAULT false,
  public_app_data boolean NOT NULL DEFAULT false,
  public_app_assets boolean NOT NULL DEFAULT false,
  allow_user_data_public boolean NOT NULL DEFAULT false,
  allow_user_assets_public boolean NOT NULL DEFAULT false,
  allow_user_sharing boolean NOT NULL DEFAULT false,
  allow_admin_private_read boolean NOT NULL DEFAULT false,
  enable_messaging boolean NOT NULL DEFAULT false
);

CREATE TABLE public.profiles (
  id uuid NOT NULL,
  display_name text,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.shared_data (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  category text NOT NULL,
  data_key text NOT NULL,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_public boolean NOT NULL DEFAULT false
);

CREATE TABLE public.user_data (
  id uuid NOT NULL DEFAULT gen_random_uuid(),
  app_id uuid NOT NULL,
  user_id uuid NOT NULL,
  category text NOT NULL,
  data_key text NOT NULL,
  data jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  is_public boolean NOT NULL DEFAULT false
);
