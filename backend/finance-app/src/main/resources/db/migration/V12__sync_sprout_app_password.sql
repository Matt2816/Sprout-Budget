-- Keep sprout_app login password aligned with SPROUT_DB_PASSWORD (Flyway placeholder).
DO $$
BEGIN
    IF EXISTS (SELECT FROM pg_catalog.pg_roles WHERE rolname = 'sprout_app') THEN
        EXECUTE format('ALTER ROLE sprout_app WITH LOGIN PASSWORD %L', '${sprout_app_password}');
    END IF;
END
$$;
