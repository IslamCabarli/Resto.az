-- Fresh dedicated database only. 10_postgis.sh installs the extension first.
\set ON_ERROR_STOP on
\getenv app_password APP_DB_PASSWORD
CREATE ROLE resto_app LOGIN PASSWORD :'app_password' NOSUPERUSER NOCREATEDB NOCREATEROLE;
REVOKE CREATE ON SCHEMA public FROM PUBLIC;
GRANT USAGE, CREATE ON SCHEMA public TO resto_app;
