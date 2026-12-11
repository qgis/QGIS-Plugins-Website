#!/usr/bin/env bash
# Runs the Qt6 check task's tests against the real pyqgis4-checker.
# shellcheck disable=SC2154  # src and out come from the derivation.
set -euo pipefail

export HOME="${TMPDIR}/home"
export PYTHONDONTWRITEBYTECODE=1
mkdir -p "${HOME}"

cp -r "${src}" "${TMPDIR}/qt6-validator"
cd "${TMPDIR}/qt6-validator"

PYTHONPATH="${PWD}" python -m unittest -v tests.test_run_check_qt6

touch "${out}"
