-- Security hardening (Supabase advisors, December 2026)
-- Applied to production through the Supabase migrations API.

-- 1. RLS helper functions referenced a table that no longer exists (public.users):
--    every policy using them failed. They now read public.trainers.
CREATE OR REPLACE FUNCTION public.get_my_user_id()
RETURNS integer
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT id FROM public.trainers WHERE supabase_uid::text = auth.uid()::text;
$$;

CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE((SELECT is_admin FROM public.trainers WHERE supabase_uid::text = auth.uid()::text), false);
$$;

-- Signed-out visitors never need them (anonymous policies use "true").
REVOKE EXECUTE ON FUNCTION public.get_my_user_id() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_my_user_id() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.is_admin() TO authenticated, service_role;

-- 2. Event-trigger function: not callable through the API.
REVOKE EXECUTE ON FUNCTION public.rls_auto_enable() FROM PUBLIC, anon, authenticated;

-- 3. Fixed search_path on the remaining functions.
ALTER FUNCTION public.normalize_form_name(text) SET search_path = public, pg_temp;
ALTER FUNCTION public.process_audit_log() SET search_path = public, pg_temp;

-- 4. Notifications: anyone holding the public key could insert a notification
--    for any user. Only the backend writes them (postgres role, bypasses RLS).
DROP POLICY IF EXISTS "System can insert notifications" ON public.notifications;

-- Users may mark their own notifications as read (used by the frontend),
-- and only the is_read column.
DROP POLICY IF EXISTS "Users can update their own notifications" ON public.notifications;
CREATE POLICY "Users can update their own notifications"
  ON public.notifications FOR UPDATE TO authenticated
  USING (user_id = public.get_my_user_id())
  WITH CHECK (user_id = public.get_my_user_id());
REVOKE INSERT, UPDATE, DELETE ON public.notifications FROM anon;
REVOKE INSERT, UPDATE, DELETE ON public.notifications FROM authenticated;
GRANT UPDATE (is_read) ON public.notifications TO authenticated;
