#!/usr/bin/env bash
# `nix run .#dev` works from any directory, so make sure the project root is a
# checkout before `dev` creates a database under it.

if [ ! -f "${MANAGE}" ]; then
    echo "error: ${0##*/} must run from inside a QGIS Plugins checkout." >&2
    echo "Looked for ${MANAGE}" >&2
    exit 1
fi
