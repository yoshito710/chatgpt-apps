-- RLS snapshot 2026-12-25: 26 policies from pg_policies CSV; whitespace normalized.
-- Reference only; not a migration. Existing policies must not be recreated blindly.
-- Requires existing tables, helper functions, grants and RLS enablement.
SET search_path = public, storage, pg_catalog;

CREATE POLICY "app_data_admin_write" ON public.app_data
  AS PERMISSIVE FOR ALL TO authenticated
  USING ((EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = app_data.app_id) AND (m.user_id = auth.uid()) AND (m.role = 'admin'::text)))))
  WITH CHECK ((EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = app_data.app_id) AND (m.user_id = auth.uid()) AND (m.role = 'admin'::text)))));

CREATE POLICY "app_data_public_read" ON public.app_data
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING (private.app_setting(app_id, 'public_app_data'::text));

CREATE POLICY "app_data_read_member" ON public.app_data
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = app_data.app_id) AND (m.user_id = auth.uid())))));

CREATE POLICY "platform_app_data_manage" ON public.app_data
  AS PERMISSIVE FOR ALL TO authenticated
  USING (private.is_platform_admin())
  WITH CHECK (private.is_platform_admin());

CREATE POLICY "members_read_own" ON public.app_members
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((user_id = auth.uid()));

CREATE POLICY "platform_members_manage" ON public.app_members
  AS PERMISSIVE FOR ALL TO authenticated
  USING (private.is_platform_admin())
  WITH CHECK (private.is_platform_admin());

CREATE POLICY "apps_read_member" ON public.apps
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = apps.id) AND (m.user_id = auth.uid())))));

CREATE POLICY "platform_apps_manage" ON public.apps
  AS PERMISSIVE FOR ALL TO authenticated
  USING (private.is_platform_admin())
  WITH CHECK (private.is_platform_admin());

CREATE POLICY "platform_profiles_read" ON public.profiles
  AS PERMISSIVE FOR SELECT TO authenticated
  USING (private.is_platform_admin());

CREATE POLICY "profiles_read_own" ON public.profiles
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((id = auth.uid()));

CREATE POLICY "profiles_update_own" ON public.profiles
  AS PERMISSIVE FOR UPDATE TO authenticated
  USING ((id = auth.uid()))
  WITH CHECK ((id = auth.uid()));

CREATE POLICY "platform_shared_data_manage" ON public.shared_data
  AS PERMISSIVE FOR ALL TO authenticated
  USING (private.is_platform_admin())
  WITH CHECK (private.is_platform_admin());

CREATE POLICY "shared_data_public_read" ON public.shared_data
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING ((is_public = true));

CREATE POLICY "shared_data_read" ON public.shared_data
  AS PERMISSIVE FOR SELECT TO authenticated
  USING (true);

CREATE POLICY "platform_user_data_read" ON public.user_data
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((private.is_platform_admin() AND private.app_setting(app_id, 'allow_admin_private_read'::text)));

CREATE POLICY "user_data_own_access" ON public.user_data
  AS PERMISSIVE FOR ALL TO authenticated
  USING (((user_id = auth.uid()) AND (EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = user_data.app_id) AND (m.user_id = auth.uid()))))))
  WITH CHECK (((user_id = auth.uid()) AND (EXISTS ( SELECT 1 FROM app_members m WHERE ((m.app_id = user_data.app_id) AND (m.user_id = auth.uid()))))));

CREATE POLICY "user_data_public_read" ON public.user_data
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING (((is_public = true) AND private.app_setting(app_id, 'allow_user_data_public'::text)));

CREATE POLICY "app_assets_admin_write" ON storage.objects
  AS PERMISSIVE FOR ALL TO authenticated
  USING (((bucket_id = 'app-assets'::text) AND (EXISTS ( SELECT 1 FROM (app_members m JOIN apps a ON ((a.id = m.app_id))) WHERE ((a.slug = (storage.foldername(objects.name))[1]) AND (m.user_id = auth.uid()) AND (m.role = 'admin'::text))))))
  WITH CHECK (((bucket_id = 'app-assets'::text) AND (EXISTS ( SELECT 1 FROM (app_members m JOIN apps a ON ((a.id = m.app_id))) WHERE ((a.slug = (storage.foldername(objects.name))[1]) AND (m.user_id = auth.uid()) AND (m.role = 'admin'::text))))));

CREATE POLICY "app_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO authenticated
  USING (((bucket_id = 'app-assets'::text) AND (EXISTS ( SELECT 1 FROM (app_members m JOIN apps a ON ((a.id = m.app_id))) WHERE ((a.slug = (storage.foldername(objects.name))[1]) AND (m.user_id = auth.uid()))))));

CREATE POLICY "platform_common_assets_manage" ON storage.objects
  AS PERMISSIVE FOR ALL TO authenticated
  USING (((bucket_id = ANY (ARRAY['shared-assets'::text, 'app-assets'::text])) AND private.is_platform_admin()))
  WITH CHECK (((bucket_id = ANY (ARRAY['shared-assets'::text, 'app-assets'::text])) AND private.is_platform_admin()));

CREATE POLICY "platform_user_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO authenticated
  USING (((bucket_id = 'user-assets'::text) AND private.is_platform_admin() AND private.app_setting_by_slug((storage.foldername(name))[2], 'allow_admin_private_read'::text)));

CREATE POLICY "public_app_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING (((bucket_id = 'app-assets'::text) AND private.app_setting_by_slug((storage.foldername(name))[1], 'public_app_assets'::text)));

CREATE POLICY "public_shared_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING (((bucket_id = 'shared-assets'::text) AND private.asset_is_public(id, bucket_id, name)));

CREATE POLICY "public_user_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO anon, authenticated
  USING (((bucket_id = 'user-assets'::text) AND private.app_setting_by_slug((storage.foldername(name))[2], 'allow_user_assets_public'::text) AND private.asset_is_public(id, bucket_id, name)));

CREATE POLICY "shared_assets_read" ON storage.objects
  AS PERMISSIVE FOR SELECT TO authenticated
  USING ((bucket_id = 'shared-assets'::text));

CREATE POLICY "user_assets_own_access" ON storage.objects
  AS PERMISSIVE FOR ALL TO authenticated
  USING (((bucket_id = 'user-assets'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text) AND (EXISTS ( SELECT 1 FROM (app_members m JOIN apps a ON ((a.id = m.app_id))) WHERE ((a.slug = (storage.foldername(name))[2]) AND (m.user_id = auth.uid()))))))
  WITH CHECK (((bucket_id = 'user-assets'::text) AND ((storage.foldername(name))[1] = (auth.uid())::text) AND (EXISTS ( SELECT 1 FROM (app_members m JOIN apps a ON ((a.id = m.app_id))) WHERE ((a.slug = (storage.foldername(name))[2]) AND (m.user_id = auth.uid()))))));
