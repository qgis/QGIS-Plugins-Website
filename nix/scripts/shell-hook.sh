#!/usr/bin/env bash
# devShell entry hook, read after dev-env.sh. It is sourced, so it never sets -e,
# because a failing command would close the user's terminal.

if [ -f "${PROJECT_ROOT}/.pre-commit-config.yaml" ] && [ -d "${PROJECT_ROOT}/.git" ]; then
    pre-commit install --install-hooks >/dev/null 2>&1 &&
        echo "pre-commit hook installed."
fi

dev-help
