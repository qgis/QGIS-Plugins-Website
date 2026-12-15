#!/usr/bin/env bash
# The Qt6 check worker. qt6-validator has its own top-level "plugins" package,
# so it runs with that folder on PYTHONPATH instead of qgis-app.
set -euo pipefail

mkdir -p "${CELERY_BROKER_FOLDER}"
cd "${PROJECT_ROOT}/qt6-validator"

PYTHONPATH="${PWD}" exec celery --app plugins worker --queues qt6 --loglevel INFO --concurrency 1
