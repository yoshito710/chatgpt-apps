-- Reference snapshot, 2026-12-25.
ALTER TABLE private.asset_visibility ADD CONSTRAINT asset_visibility_pkey PRIMARY KEY (object_id);
ALTER TABLE private.platform_admins ADD CONSTRAINT platform_admins_pkey PRIMARY KEY (user_id);
ALTER TABLE private.platform_admins ADD CONSTRAINT platform_admins_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) ON DELETE CASCADE;
