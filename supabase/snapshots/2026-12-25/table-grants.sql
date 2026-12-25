-- Reference only: 100 exported privilege rows, grantor postgres.
-- Not a migration; existing grants and ownership must be reconciled separately.
-- postgres has all seven standard table privileges with grant option on all eight tables.
-- Other grants observed:
GRANT SELECT ON public.app_data, public.shared_data, public.user_data TO anon;
GRANT DELETE, INSERT, SELECT, UPDATE ON public.app_data, public.app_members, public.shared_data, public.user_data TO authenticated;
GRANT INSERT, SELECT, UPDATE ON public.apps TO authenticated;
GRANT SELECT ON public.profiles TO authenticated;
GRANT REFERENCES, TRIGGER, TRUNCATE ON public.app_data, public.app_members, public.apps, public.shared_data, public.user_data TO service_role;
GRANT INSERT, REFERENCES, SELECT, TRIGGER, TRUNCATE, UPDATE ON public.profiles TO service_role;
-- No non-postgres grants returned for private tables.
-- Verify effective permissions, inherited roles and column grants separately.
