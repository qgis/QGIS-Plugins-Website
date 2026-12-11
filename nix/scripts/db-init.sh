#!/usr/bin/env bash
# Enable PostGIS for every new database and create the project database once.
set -euo pipefail

psql --dbname=template1 --quiet --command="CREATE EXTENSION IF NOT EXISTS postgis;"

exists="$(psql --dbname=postgres --tuples-only --no-align \
    --command="SELECT 1 FROM pg_database WHERE datname = '${PGDATABASE}'")"
if [ -z "${exists}" ]; then
    createdb "${PGDATABASE}"
fi
