#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
# Only register cleanup after creating our own empty database.
test_db="camagru_test_$$"
docker compose exec -T db createdb -U postgres "$test_db"
trap 'docker compose exec -T db dropdb -U postgres "$test_db"' EXIT

run_sql() {
    docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U postgres -d "$test_db"
}
run_sql < database/schema.sql
run_sql <<'SQL'
INSERT INTO users (username, email, password_hash)
VALUES ('Alice', 'alice@example.invalid', 'fixture'), ('Bob', 'bob@example.invalid', 'fixture');
SQL
run_sql < database/schema.sql
run_sql < database/test.sql
