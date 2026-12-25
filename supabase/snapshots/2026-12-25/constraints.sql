-- Reference snapshot from exported pg_constraint CSV, 2026-12-25.
-- Apply only after tables exist; not a standalone migration.
SET search_path = public, pg_catalog;
ALTER TABLE public.app_data ADD CONSTRAINT app_data_app_id_category_data_key_key UNIQUE (app_id, category, data_key);
ALTER TABLE public.app_data ADD CONSTRAINT app_data_pkey PRIMARY KEY (id);
ALTER TABLE public.app_members ADD CONSTRAINT app_members_pkey PRIMARY KEY (app_id, user_id);
ALTER TABLE public.app_members ADD CONSTRAINT app_members_role_check CHECK ((role = ANY (ARRAY['admin'::text, 'member'::text])));
ALTER TABLE public.apps ADD CONSTRAINT apps_pkey PRIMARY KEY (id);
ALTER TABLE public.apps ADD CONSTRAINT apps_slug_key UNIQUE (slug);
ALTER TABLE public.profiles ADD CONSTRAINT profiles_pkey PRIMARY KEY (id);
ALTER TABLE public.shared_data ADD CONSTRAINT shared_data_category_data_key_key UNIQUE (category, data_key);
ALTER TABLE public.shared_data ADD CONSTRAINT shared_data_pkey PRIMARY KEY (id);
ALTER TABLE public.user_data ADD CONSTRAINT user_data_app_id_user_id_category_data_key_key UNIQUE (app_id, user_id, category, data_key);
ALTER TABLE public.user_data ADD CONSTRAINT user_data_pkey PRIMARY KEY (id);
ALTER TABLE public.app_data ADD CONSTRAINT app_data_app_id_fkey FOREIGN KEY (app_id) REFERENCES apps(id) ON DELETE CASCADE;
ALTER TABLE public.app_members ADD CONSTRAINT app_members_app_id_fkey FOREIGN KEY (app_id) REFERENCES apps(id) ON DELETE CASCADE;
ALTER TABLE public.app_members ADD CONSTRAINT app_members_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.profiles ADD CONSTRAINT profiles_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;
ALTER TABLE public.user_data ADD CONSTRAINT user_data_app_id_fkey FOREIGN KEY (app_id) REFERENCES apps(id) ON DELETE CASCADE;
ALTER TABLE public.user_data ADD CONSTRAINT user_data_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
