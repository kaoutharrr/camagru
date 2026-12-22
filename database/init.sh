#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
docker compose up -d --wait db
docker compose exec -T db psql -X -v ON_ERROR_STOP=1 -U postgres -d camagru < database/schema.sql
