#!/usr/bin/env bash
# The part of the development environment that depends on the checkout. The
# shell hook and `dev` both read it, so it never exits or sets -e.

PROJECT_ROOT="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
export PROJECT_ROOT

export DJANGO_DIR="${PROJECT_ROOT}/qgis-app"
export MANAGE="${DJANGO_DIR}/manage.py"
export PYTHONPATH="${DJANGO_DIR}"

# libpq reads a path as a socket directory.
export PGDATA="${PROJECT_ROOT}/.state/pgdata"
export PGHOST="${PROJECT_ROOT}/.state/run"
export DB_HOST="${PGHOST}"

export MEDIA_ROOT="${PROJECT_ROOT}/.state/media"
export STATIC_ROOT="${PROJECT_ROOT}/.state/static"
# A subdirectory, because rebuilding the index removes this directory.
export HAYSTACK_WHOOSH_PATH="${PROJECT_ROOT}/.state/search/whoosh_index"

# The site, its worker and the Qt6 worker pass tasks through this folder.
export CELERY_BROKER_FOLDER="${PROJECT_ROOT}/.state/celery"

export GEOIP_DIR="${PROJECT_ROOT}/.state/geoip"
export GEOIP_PATH="${GEOIP_DIR}/"
