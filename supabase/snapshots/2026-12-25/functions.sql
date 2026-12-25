-- Reference snapshot from CSV, 2026-12-25. Formatting normalized.
-- Requires private tables, public tables, storage and separate grants.
CREATE OR REPLACE FUNCTION private.app_setting(target_app uuid, setting_name text)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT COALESCE((SELECT CASE setting_name
 WHEN 'public_app_data' THEN a.public_app_data
 WHEN 'public_app_assets' THEN a.public_app_assets
 WHEN 'allow_user_data_public' THEN a.allow_user_data_public
 WHEN 'allow_user_assets_public' THEN a.allow_user_assets_public
 WHEN 'allow_admin_private_read' THEN a.allow_admin_private_read
 ELSE false END FROM public.apps a WHERE a.id = target_app), false);
$function$;
CREATE OR REPLACE FUNCTION private.app_setting_by_slug(target_slug text, setting_name text)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT COALESCE((SELECT private.app_setting(a.id, setting_name) FROM public.apps a WHERE a.slug = target_slug), false);
$function$;
CREATE OR REPLACE FUNCTION private.asset_is_public(target_id uuid, target_bucket text, target_name text)
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT EXISTS (SELECT 1 FROM private.asset_visibility v WHERE v.object_id = target_id AND v.bucket_id = target_bucket AND v.object_name = target_name AND v.is_public = true);
$function$;
CREATE OR REPLACE FUNCTION private.is_platform_admin()
 RETURNS boolean LANGUAGE sql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
 SELECT EXISTS (SELECT 1 FROM private.platform_admins WHERE user_id = auth.uid());
$function$;
CREATE OR REPLACE FUNCTION public.admin_app_stats()
 RETURNS TABLE(app_id uuid, slug text, app_name text, member_count bigint, common_data_count bigint, user_data_count bigint, common_asset_count bigint, user_asset_count bigint)
 LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
 IF NOT private.is_platform_admin() THEN RAISE EXCEPTION 'Permission denied'; END IF;
 RETURN QUERY SELECT a.id, a.slug::text, a.name::text,
 (SELECT COUNT(*) FROM public.app_members m WHERE m.app_id = a.id),
 (SELECT COUNT(*) FROM public.app_data d WHERE d.app_id = a.id),
 (SELECT COUNT(*) FROM public.user_data d WHERE d.app_id = a.id),
 (SELECT COUNT(*) FROM storage.objects o WHERE o.bucket_id = 'app-assets' AND (storage.foldername(o.name))[1] = a.slug),
 (SELECT COUNT(*) FROM storage.objects o WHERE o.bucket_id = 'user-assets' AND (storage.foldername(o.name))[2] = a.slug)
 FROM public.apps a ORDER BY a.slug;
END;
$function$;
CREATE OR REPLACE FUNCTION public.admin_check()
 RETURNS boolean LANGUAGE sql STABLE SET search_path TO ''
AS $function$ SELECT private.is_platform_admin(); $function$;
CREATE OR REPLACE FUNCTION public.admin_dashboard()
 RETURNS jsonb LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
 IF NOT private.is_platform_admin() THEN RAISE EXCEPTION 'Permission denied'; END IF;
 RETURN jsonb_build_object(
 'apps',(SELECT COUNT(*) FROM public.apps),
 'users',(SELECT COUNT(*) FROM auth.users),
 'shared_data',(SELECT COUNT(*) FROM public.shared_data),
 'app_data',(SELECT COUNT(*) FROM public.app_data),
 'user_data',(SELECT COUNT(*) FROM public.user_data),
 'assets',(SELECT COUNT(*) FROM storage.objects),
 'database_bytes',pg_database_size(current_database()),
 'storage_bytes',(SELECT COALESCE(SUM(CASE WHEN metadata->>'size' ~ '^[0-9]+$' THEN (metadata->>'size')::bigint ELSE 0 END),0) FROM storage.objects));
END;
$function$;
CREATE OR REPLACE FUNCTION public.admin_list_users()
 RETURNS TABLE(user_id uuid, email text, display_name text, created_at timestamp with time zone, last_sign_in_at timestamp with time zone)
 LANGUAGE plpgsql STABLE SECURITY DEFINER SET search_path TO ''
AS $function$
BEGIN
 IF NOT private.is_platform_admin() THEN RAISE EXCEPTION 'Permission denied'; END IF;
 RETURN QUERY SELECT u.id,u.email::text,p.display_name::text,u.created_at,u.last_sign_in_at FROM auth.users u LEFT JOIN public.profiles p ON p.id = u.id ORDER BY u.created_at DESC;
END;
$function$;
CREATE OR REPLACE FUNCTION public.rls_auto_enable()
 RETURNS event_trigger LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'pg_catalog', 'pg_temp'
AS $function$
DECLARE cmd record;
BEGIN
 FOR cmd IN SELECT * FROM pg_event_trigger_ddl_commands()
 WHERE command_tag IN ('CREATE TABLE', 'CREATE TABLE AS', 'SELECT INTO') AND object_type IN ('table','partitioned table')
 LOOP
 IF cmd.schema_name IS NOT NULL AND cmd.schema_name IN ('public') AND cmd.schema_name NOT IN ('pg_catalog','information_schema') AND cmd.schema_name NOT LIKE 'pg_toast%' AND cmd.schema_name NOT LIKE 'pg_temp%' THEN
 BEGIN
 EXECUTE format('alter table if exists %s enable row level security', cmd.object_identity);
 RAISE LOG 'rls_auto_enable: enabled RLS on %', cmd.object_identity;
 EXCEPTION WHEN OTHERS THEN
 RAISE LOG 'rls_auto_enable: failed to enable RLS on %', cmd.object_identity;
 RAISE;
 END;
 ELSE
 RAISE LOG 'rls_auto_enable: skip % (either system schema or not in enforced list: %.)', cmd.object_identity, cmd.schema_name;
 END IF;
 END LOOP;
END;
$function$;
CREATE OR REPLACE FUNCTION public.set_asset_visibility(target_bucket text, target_name text, make_public boolean)
 RETURNS boolean LANGUAGE plpgsql SECURITY DEFINER SET search_path TO ''
AS $function$
DECLARE asset_id UUID; allowed BOOLEAN := false;
BEGIN
 IF auth.uid() IS NULL OR make_public IS NULL THEN RAISE EXCEPTION 'Permission denied'; END IF;
 IF target_bucket = 'shared-assets' THEN
 allowed := private.is_platform_admin();
 ELSIF target_bucket = 'user-assets' THEN
 allowed := ((storage.foldername(target_name))[1] = auth.uid()::text AND EXISTS (
 SELECT 1 FROM public.app_members m JOIN public.apps a ON a.id = m.app_id
 WHERE m.user_id = auth.uid() AND a.slug = (storage.foldername(target_name))[2] AND (NOT make_public OR a.allow_user_assets_public)));
 END IF;
 IF allowed IS NOT TRUE THEN RAISE EXCEPTION 'Permission denied'; END IF;
 SELECT o.id INTO asset_id FROM storage.objects o WHERE o.bucket_id = target_bucket AND o.name = target_name;
 IF asset_id IS NULL THEN RAISE EXCEPTION 'Asset not found'; END IF;
 INSERT INTO private.asset_visibility (object_id,bucket_id,object_name,is_public)
 VALUES (asset_id,target_bucket,target_name,make_public)
 ON CONFLICT (object_id) DO UPDATE SET bucket_id = EXCLUDED.bucket_id, object_name = EXCLUDED.object_name, is_public = EXCLUDED.is_public, updated_at = now();
 RETURN true;
END;
$function$;
