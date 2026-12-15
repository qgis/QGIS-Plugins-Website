#!/usr/bin/env bash
# The Celery worker for uploads, scans and e-mails. The Qt6 check has its own
# queue and container, so its tasks wait in the broker folder.
set -euo pipefail

cd "${DJANGO_DIR}"

exec celery --app plugins worker --loglevel INFO --concurrency 2
