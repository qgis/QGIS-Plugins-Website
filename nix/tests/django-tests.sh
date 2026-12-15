#!/usr/bin/env bash
# Runs the Django test suite against a PostGIS cluster in the build sandbox.
# shellcheck disable=SC2154  # app, geoipDb and out come from the derivation.
set -euo pipefail

export HOME="${TMPDIR}/home"
export PYTHONDONTWRITEBYTECODE=1
export PGDATA="${TMPDIR}/pgdata"
export PGHOST="${TMPDIR}/pgsocket"
export PGUSER="qgisplugins"
export PGDATABASE="qgisplugins"
mkdir -p "${HOME}" "${PGHOST}"

echo "== Starting PostgreSQL =="
initdb --username="${PGUSER}" --auth=trust --encoding=UTF8 --locale=C \
    --pgdata="${PGDATA}" >/dev/null

cat >>"${PGDATA}/postgresql.conf" <<CONF

listen_addresses = ''
unix_socket_directories = '${PGHOST}'
fsync = off
CONF

pg_ctl start --pgdata="${PGDATA}" --log="${TMPDIR}/postgres.log" --wait >/dev/null
trap 'pg_ctl stop --pgdata="${PGDATA}" --mode=immediate >/dev/null 2>&1 || true' EXIT

# Into template1, so the database the test runner creates inherits it.
psql --dbname=template1 --quiet --command="CREATE EXTENSION IF NOT EXISTS postgis;"
createdb "${PGDATABASE}"

export DB_NAME="${PGDATABASE}"
export DB_USER="${PGUSER}"
export DB_HOST="${PGHOST}"
export DB_PORT="5432"
export DB_PASSWORD=""
export DEBUG="False"
export DJANGO_SETTINGS_MODULE="settings_docker"
export SECRET_KEY="django-tests-only"

# The sandbox has no RabbitMQ. Tasks the tests do not mock go to memory.
export BROKER_URL="memory://"

export MEDIA_ROOT="${TMPDIR}/media"
export STATIC_ROOT="${TMPDIR}/static"
export HAYSTACK_WHOOSH_PATH="${TMPDIR}/search/whoosh_index"
export GEOIP_PATH="${TMPDIR}/geoip"
mkdir -p "${MEDIA_ROOT}" "${STATIC_ROOT}" "${GEOIP_PATH}"

# MaxMind's test data, which the per country download test looks up.
cp "${geoipDb}" "${GEOIP_PATH}/GeoLite2-City.mmdb"

# Several tests write to MEDIA_ROOT paths relative to qgis-app, so the suite
# runs from a writable copy of the packaged project.
cp -r "${app}/share/qgis-plugins/qgis-app" "${TMPDIR}/qgis-app"
chmod -R u+w "${TMPDIR}/qgis-app"
cd "${TMPDIR}/qgis-app"
export PYTHONPATH="${PWD}"

# Several tests set MEDIA_ROOT to api/tests. A checkout only has it after
# an earlier upload created it, and the templates write into it.
mkdir -p api/tests

echo "== makemigrations --check =="
python manage.py makemigrations --check --dry-run

echo "== migrate =="
python manage.py migrate --noinput

echo "== test =="
python manage.py test --noinput

touch "${out}"
