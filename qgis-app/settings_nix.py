"""Settings for the Nix development environment.

settings_docker.py already reads the database connection and the paths from the
environment, which the dev shell exports. This module owns the database role,
gives the shell a signing key, points Celery at a broker in .state/celery and
tells db-restore where to look, then lets settings_local.py win.
"""

import getpass
import os

from settings_docker import *  # noqa: F401,F403
from settings_docker import (
    DATABASES,
    SIMPLE_JWT,
    SITE_ROOT,
    apply_local_settings_override,
)

# initdb makes whoever created the cluster its only role, so connect as them.
DATABASES["default"]["USER"] = os.environ.get("DB_USER") or getpass.getuser()

# A key for this laptop only. Every server sets its own.
SECRET_KEY = os.environ.get("SECRET_KEY") or "insecure-nix-dev-shell-key"
SIMPLE_JWT["SIGNING_KEY"] = SECRET_KEY

# The dev stack's worker and Django share a broker in a folder, so no RabbitMQ.
_celery_dir = os.environ.get("CELERY_BROKER_FOLDER") or os.path.join(
    os.path.dirname(SITE_ROOT), ".state", "celery"
)
os.makedirs(_celery_dir, exist_ok=True)
CELERY_BROKER_URL = "filesystem://"
CELERY_BROKER_TRANSPORT_OPTIONS = {
    "data_folder_in": _celery_dir,
    "data_folder_out": _celery_dir,
    # Kombu's default is a relative "control", which lands in each process's cwd.
    "control_folder": os.path.join(_celery_dir, "control"),
}
# Nothing reads task results, and the rpc backend needs RabbitMQ.
CELERY_RESULT_BACKEND = None

# Tasks such as generate_plugins_xml fetch from this site. Keep them local.
_runserver_addr = os.environ.get("QGISPLUGINS_RUNSERVER_ADDR", "127.0.0.1:8000")
DEFAULT_PLUGINS_SITE = f"http://{_runserver_addr}/"

# Where db-restore looks for latest-gis.dmp. Point it at a copy of the live
# backups in settings_local.py.
QGISPLUGINS_BACKUP_DIR = os.path.join(os.path.dirname(SITE_ROOT), "backups")

# Applied again so settings_local.py keeps the last word over the lines above.
apply_local_settings_override(globals())
