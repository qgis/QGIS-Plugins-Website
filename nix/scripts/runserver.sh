#!/usr/bin/env bash
# The Django development server. It binds to localhost unless
# QGISPLUGINS_RUNSERVER_ADDR says otherwise.
set -euo pipefail

# Every page writes navigation_rendered.json into MEDIA_ROOT.
mkdir -p "${MEDIA_ROOT}"

exec python "${MANAGE}" runserver "${QGISPLUGINS_RUNSERVER_ADDR:-127.0.0.1:8000}"
