#!/usr/bin/env bash
# Run the Django test suite, or the test labels passed as arguments. Several
# tests use MEDIA_ROOT paths relative to qgis-app, so run from there.
set -euo pipefail

cd "${DJANGO_DIR}"

exec python "${MANAGE}" test "$@"
