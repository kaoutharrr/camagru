SET client_min_messages = warning;
\ir schema.sql

BEGIN;
\getenv app_password APP_DB_PASSWORD
SELECT 'CREATE ROLE camagru_app LOGIN'
WHERE NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'camagru_app')
\gexec
ALTER ROLE camagru_app PASSWORD :'app_password';
GRANT CONNECT ON DATABASE camagru TO camagru_app;
GRANT USAGE ON SCHEMA public TO camagru_app;
GRANT SELECT, INSERT, UPDATE, DELETE ON
    users, sessions, user_tokens, photos, likes, comments TO camagru_app;
COMMIT;
