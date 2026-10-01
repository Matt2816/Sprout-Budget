-- Allow the recurring scheduler (no JWT / no app.current_tenant_id) to discover
-- which tenants have due rules. FORCE RLS would otherwise hide all rows from sprout_app.
-- Owned by sprout (BYPASSRLS); sprout_app only gets EXECUTE.

CREATE OR REPLACE FUNCTION list_tenants_with_due_recurring(p_as_of date)
RETURNS TABLE(tenant_id uuid)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
    SELECT DISTINCT rt.tenant_id
    FROM recurring_transactions rt
    WHERE rt.deleted_at IS NULL
      AND rt.is_active = true
      AND rt.next_due_date <= p_as_of
    ORDER BY rt.tenant_id;
$$;

REVOKE ALL ON FUNCTION list_tenants_with_due_recurring(date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION list_tenants_with_due_recurring(date) TO sprout_app;
