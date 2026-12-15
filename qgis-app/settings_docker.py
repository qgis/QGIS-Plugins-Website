import ast
import importlib.util
import os
import sys
from pathlib import Path

from celery.schedules import crontab
from settings import *

SITE_ROOT = os.path.dirname(os.path.realpath(__file__))
from datetime import timedelta

from django.contrib.staticfiles.storage import ManifestStaticFilesStorage

DEBUG = os.environ.get("DEBUG", "True").strip().lower() in ("1", "true", "yes")
THUMBNAIL_DEBUG = DEBUG

# Public hostnames, comma separated. Unset, the Docker stack answers any host.
_domains = os.environ.get("DOMAIN_NAME", "")
_hosts = [host.strip() for host in _domains.split(",") if host.strip()]
ALLOWED_HOSTS = _hosts or ["*"]
CSRF_TRUSTED_ORIGINS = [f"https://{host}" for host in _hosts]

# Absolute filesystem path to the directory that will hold user-uploaded files.
# Example: "/var/www/example.com/media/"
MEDIA_ROOT = os.environ.get("MEDIA_ROOT", "/home/web/media/")

# URL that handles the media served from MEDIA_ROOT. Make sure to use a
# trailing slash.
# Examples: "http://example.com/media/", "http://media.example.com/"
# MEDIA_URL = '/media/'
# setting full MEDIA_URL to be able to use it for the feeds
MEDIA_URL = "/media/"

# Absolute path to the directory static files should be collected to.
# Don't put anything in this directory yourself; store your static files
# in apps' "static/" subdirectories and in STATICFILES_DIRS.
# Example: "/var/www/example.com/static/"
STATIC_ROOT = os.environ.get("STATIC_ROOT", "/home/web/static/")

# URL prefix for static files.
# Example: "http://example.com/static/", "http://static.example.com/"
STATIC_URL = "/static/"

# Manage static files storage ensuring that their
# filenames contain a hash of their content for cache busting
# STATICFILES_STORAGE = 'django.contrib.staticfiles.storage.ManifestStaticFilesStorage'


# Make this unique, and don't share it with anybody.
#
# Read from the environment with no fallback: this is a public repository, so a
# literal here is a published signing key, and a default would let a
# misconfigured deployment keep using it silently. Missing variable is a hard
# failure at import time by design.
#
# Generate one with:
#   python -c "from django.core.management.utils import get_random_secret_key
#   print(get_random_secret_key())"
SECRET_KEY = os.environ.get("SECRET_KEY")

INSTALLED_APPS = [
    "django.contrib.auth",
    "django.contrib.contenttypes",
    "django.contrib.sessions",
    "django.contrib.sites",
    "django.contrib.messages",
    # Uncomment the next line to enable the admin:
    "django.contrib.admin",
    # Uncomment the next line to enable admin documentation:
    # 'django.contrib.admindocs',
    "django.contrib.staticfiles",
    "django.contrib.flatpages",
    # full text search postgres
    "django.contrib.postgres",
    # ABP:
    "plugins",
    "django.contrib.humanize",
    "django.contrib.syndication",
    "bootstrap_pagination",
    "sortable_listview",
    "lib",  # Container for small tags and functions
    "sorl.thumbnail",
    "taggit",
    "taggit_autosuggest",
    "taggit_templatetags",
    "haystack",
    "simplemenu",
    "tinymce",
    "rpc4django",
    "preferences",
    "rest_framework",
    "rest_framework.authtoken",
    "rest_framework_simplejwt",
    "rest_framework_simplejwt.token_blacklist",
    "sorl_thumbnail_serializer",  # serialize image
    "drf_multiple_model",
    "drf_yasg",
    "matomo",
    # Webpack
    "webpack_loader",
    # Social authentication
    "allauth",
    "allauth.account",
    "allauth.socialaccount",
    "allauth.socialaccount.providers.google",
    "allauth.socialaccount.providers.github",
    "allauth.socialaccount.providers.gitlab",
    "allauth.socialaccount.providers.openstreetmap",
    "allauth.socialaccount.providers.microsoft",
    "allauth.socialaccount.providers.apple",
    "allauth.socialaccount.providers.linkedin_oauth2",
    "allauth.socialaccount.providers.telegram",
]


def _db(name: str, legacy: str, default: str) -> str:
    """Read a database setting, preferring the name the Nix infrastructure passes.

    docker-compose still passes the DATABASE_* names, so they work as a fallback.
    """
    return os.environ.get(name) or os.environ.get(legacy) or default


# The defaults reach a local PostgreSQL over its unix socket.
DATABASES = {
    "default": {
        "ENGINE": "django.contrib.gis.db.backends.postgis",
        "NAME": _db("DB_NAME", "DATABASE_NAME", "qgisplugins"),
        "USER": _db("DB_USER", "DATABASE_USERNAME", "qgisplugins"),
        "PASSWORD": _db("DB_PASSWORD", "DATABASE_PASSWORD", ""),
        "HOST": _db("DB_HOST", "DATABASE_HOST", "/var/run/postgresql"),
        "PORT": _db("DB_PORT", "DATABASE_PORT", "5432"),
        "TEST": {
            "NAME": "unittests",
        },
    }
}

# GeoDjango loads libgdal and libgeos with ctypes, which cannot search the Nix store.
GDAL_LIBRARY_PATH = os.environ.get("GDAL_LIBRARY_PATH")
GEOS_LIBRARY_PATH = os.environ.get("GEOS_LIBRARY_PATH")

PAGINATION_DEFAULT_PAGINATION = 20
PAGINATION_DEFAULT_PAGINATION_HUB = 30
LOGIN_REDIRECT_URL = "/"
LOGOUT_REDIRECT_URL = "/"

ACCOUNT_SIGNUP_FIELDS = ["email", "username*", "password1*", "password2*"]
ACCOUNT_LOGIN_METHODS = {"username"}
ACCOUNT_EMAIL_VERIFICATION = "none"
ACCOUNT_SIGNUP_ENABLED = False

SOCIALACCOUNT_PROVIDERS = {
    "google": {
        "SCOPE": ["profile", "email"],
        "AUTH_PARAMS": {"access_type": "online"},
    },
    "github": {
        "SCOPE": ["user:email"],
    },
    "gitlab": {
        "SCOPE": ["read_user"],
    },
    "openstreetmap": {},
    "microsoft": {
        "tenant": "common",
        "SCOPE": ["User.Read"],
    },
    "apple": {},
    "linkedin_oauth2": {
        "SCOPE": ["openid", "profile", "email"],
    },
    "telegram": {},
}

SOCIALACCOUNT_ADAPTER = "social_adapters.SocialAccountAdapter"
SOCIALACCOUNT_AUTO_SIGNUP = False
SOCIALACCOUNT_LOGIN_ON_GET = True
SOCIALACCOUNT_FORMS = {"signup": "social_forms.SocialSignupForm"}
SERVE_STATIC_MEDIA = DEBUG
DEFAULT_PLUGINS_SITE = os.environ.get(
    "DEFAULT_PLUGINS_SITE", "https://plugins.qgis.org/"
)

# See fig.yml file for postfix container definition
#
EMAIL_BACKEND = os.environ.get(
    "EMAIL_BACKEND", "django.core.mail.backends.smtp.EmailBackend"
)
# Host for sending e-mail.
EMAIL_HOST = os.environ.get("EMAIL_HOST", "smtp")
# Port for sending e-mail.
EMAIL_PORT = int(os.environ.get("EMAIL_PORT", "25"))
# SMTP authentication information for EMAIL_HOST.
# See fig.yml for where these are defined
EMAIL_HOST_USER = os.environ.get("EMAIL_HOST_USER", "automation")
EMAIL_HOST_PASSWORD = os.environ.get("EMAIL_HOST_PASSWORD", "docker")
EMAIL_USE_TLS = ast.literal_eval(os.environ.get("EMAIL_USE_TLS", "False"))
EMAIL_SUBJECT_PREFIX = os.environ.get("EMAIL_SUBJECT_PREFIX", "[QGIS Plugins]")
# Max BCC recipients per message when broadcasting a plugin email communication.
# Many SMTP providers reject messages with more than ~50 BCC recipients, so the
# recipient list is split into batches of this size.
EMAIL_COMMUNICATION_BATCH_SIZE = int(
    os.environ.get("EMAIL_COMMUNICATION_BATCH_SIZE", "50")
)

# django uploaded file permission
FILE_UPLOAD_PERMISSIONS = 0o644

REST_FRAMEWORK = {
    "TEST_REQUEST_DEFAULT_FORMAT": "json",
}

GEOIP_PATH = os.environ.get("GEOIP_PATH", "/var/opt/maxmind/")
METABASE_DOWNLOAD_STATS_URL = os.environ.get("METABASE_DOWNLOAD_STATS_URL", "/metabase")
CELERY_RESULT_BACKEND = "rpc://"
CELERY_BROKER_URL = os.environ.get("BROKER_URL", "amqp://rabbitmq:5672")
CELERY_BEAT_SCHEDULE = {
    "generate_plugins_xml": {
        "task": "plugins.tasks.generate_plugins_xml.generate_plugins_xml",
        "schedule": crontab(minute="*/10"),  # Execute every 10 minutes.
        "kwargs": {"site": DEFAULT_PLUGINS_SITE},
    },
    "update_qgis_versions": {
        "task": "plugins.tasks.update_qgis_versions.update_qgis_versions",
        "schedule": crontab(minute="*/30"),  # Execute every 30 minutes.
    },
    # Index synchronization sometimes fails when deleting
    # a plugin and None is listed in the search list. So I think
    # it would be better if we rebuild the index frequently
    "rebuild_search_index": {
        "task": "plugins.tasks.rebuild_search_index.rebuild_search_index",
        "schedule": crontab(minute=0, hour=3),  # Execute every day at 3 AM.
    },
    "get_sustaining_members": {
        "task": "plugins.tasks.get_sustaining_members.get_sustaining_members",
        "schedule": crontab(minute="*/30"),  # Execute every 30 minutes.
    },
    "delete_marked_plugins": {
        "task": "plugins.tasks.delete_marked_plugins.delete_marked_plugins",
        "schedule": crontab(minute=0, hour=2),  # Execute every day at 2 AM.
        "kwargs": {"days": 30},  # Delete items marked for 30+ days
    },
    "send_pending_email_confirmations": {
        "task": "plugins.tasks.trigger_email_confirmation.send_pending_email_confirmations",
        "schedule": crontab(
            minute=0, hour=4, day_of_month=1
        ),  # 04:00 on 1st of every month
    },
    "send_anniversary_reverifications": {
        "task": "plugins.tasks.trigger_annual_reverification.send_anniversary_reverifications",
        "schedule": crontab(
            minute=30, hour=4
        ),  # 04:30 daily, staggered by first-publish anniversary
    },
}
CELERY_IMPORTS = ("plugins.tasks",)
# Set plugin token access and refresh validity to a very long duration
SIMPLE_JWT = {
    "ACCESS_TOKEN_LIFETIME": timedelta(days=365 * 1000),
    "REFRESH_TOKEN_LIFETIME": timedelta(days=365 * 1000),
    "SIGNING_KEY": SECRET_KEY,
}

MATOMO_SITE_ID = "2"
MATOMO_URL = "//matomo.qgis.org/"

# Default primary key type
DEFAULT_AUTO_FIELD = "django.db.models.AutoField"

# allauth requires its AccountMiddleware
MIDDLEWARE.append("allauth.account.middleware.AccountMiddleware")

# urls.py registers debug_toolbar.urls whenever DEBUG is on, but the
# INSTALLED_APPS list above (which replaces the one from settings.py rather than
# extending it) never included the app itself. That mismatch was survivable
# until django-debug-toolbar 7, which added a HistoryEntry model: importing the
# package with the app uninstalled now raises
#   RuntimeError: Model class debug_toolbar.models.HistoryEntry doesn't declare
#   an explicit app_label and isn't in an application in INSTALLED_APPS
# which breaks manage.py outright with DEBUG=True (the local default).
#
# Excluded under the test runner. DEBUG here is read from the environment at
# import time (True locally), but the runner forces settings.DEBUG = False
# afterwards -- so urls.py skips the "djdt" routes while the app and its
# middleware would still be loaded, and every response that renders the toolbar
# dies with NoReverseMatch: 'djdt' is not a registered namespace.
IS_RUNNING_TESTS = "test" in sys.argv

if DEBUG and not IS_RUNNING_TESTS:
    INSTALLED_APPS += ["debug_toolbar"]
    MIDDLEWARE.append("debug_toolbar.middleware.DebugToolbarMiddleware")


# Set the maximum PLUGIN_MAX_UPLOAD_SIZE size to 25MB
# When changing this, make sure to also change the
# corresponding value in the "client_max_body_size" in
# the prod-ssl.conf and staging-ssl.conf
# files.
PLUGIN_MAX_UPLOAD_SIZE = os.environ.get(
    "PLUGIN_MAX_UPLOAD_SIZE", 25000000
)  # Default is 25MB

# RPC2 Max upload size
DATA_UPLOAD_MAX_MEMORY_SIZE = PLUGIN_MAX_UPLOAD_SIZE  # same as max allowed plugin size

# Plugin Notification Recipients Group Name
# used to send notifications when a new plugin
# or a new version is uploaded. This group usually
# contains the plugin approvers
# but can be customized.
NOTIFICATION_RECIPIENTS_GROUP_NAME = os.environ.get(
    "NOTIFICATION_RECIPIENTS_GROUP_NAME", "Plugin Notification Recipients"
)

# Sentry
SENTRY_DSN = os.environ.get("SENTRY_DSN", "")
SENTRY_RATE = os.environ.get("SENTRY_RATE", 1.0)

if SENTRY_DSN and SENTRY_DSN != "":
    import sentry_sdk
    from sentry_sdk.types import Event, Hint

    def before_send(event: Event, hint: Hint):
        exc = hint.get("exc_info", (None,))[1]
        if isinstance(exc, OSError) and "write error" in str(exc):
            return None  # Drop the event
        return event

    sentry_sdk.init(
        dsn=SENTRY_DSN,
        traces_sample_rate=SENTRY_RATE,
        before_send=before_send,
    )

# Webpack
WEBPACK_LOADER = {
    "DEFAULT": {
        "BUNDLE_DIR_NAME": "bundles",
        "STATS_FILE": os.path.join(SITE_ROOT, "webpack-stats.json"),
    }
}

CURRENT_QGIS_MAJOR_VERSION = os.environ.get("CURRENT_QGIS_MAJOR_VERSION", "3")
NEW_QGIS_MAJOR_VERSION = os.environ.get("NEW_QGIS_MAJOR_VERSION", "4")

# News and Updated menus
NEWS_MENU = [
    {
        "name": f"QGIS {NEW_QGIS_MAJOR_VERSION} Ready",
        "url": "/plugins/new_qgis_ready/",
        "order": 0,
        "is_highlighted": True,
    },
    {
        "name": "New Plugins",
        "url": "/plugins/fresh/",
        "order": 1,
    },
    {
        "name": "Updated Plugins",
        "url": "/plugins/latest/",
        "order": 2,
    },
]

# Featured, popular, most downloaded
TOP_MENU = [
    # Hidden for now, as we didn't set rules for featured plugins
    # Uncomment the following lines when ready to use featured plugins
    # {
    #     'name': 'Featured',
    #     'url': '/plugins/featured/',
    #     'order': 0,
    # },
    {
        "name": "Popular",
        "url": "/plugins/popular/",
        "order": 1,
    },
    {
        "name": "Most Downloaded",
        "url": "/plugins/most_downloaded/",
        "order": 2,
    },
]

# Review Resolved, Review Pending, Awaiting Review
REVIEW_MENU = [
    {
        "name": "Review Resolved",
        "url": "/plugins/feedback_completed/",
        "order": 0,
    },
    {
        "name": "Review Pending",
        "url": "/plugins/feedback_received/",
        "order": 1,
    },
    {
        "name": "Awaiting Review",
        "url": "/plugins/feedback_pending/",
        "order": 2,
    },
    {
        "name": "Awaiting Deletion",
        "url": "/plugins/awaiting_deletion/",
        "order": 3,
    },
]

# Stable, experimental, server, deprecated
OTHER_MENU = [
    {
        "name": "Stable",
        "url": "/plugins/stable/",
        "order": 0,
    },
    {
        "name": "Experimental",
        "url": "/plugins/experimental/",
        "order": 1,
    },
    {
        "name": "Server",
        "url": "/plugins/server/",
        "order": 2,
    },
    {
        "name": "Deprecated",
        "url": "/plugins/deprecated/",
        "order": 3,
    },
]

# News menus, Top menus, Other menus
PLUGINS_CATEGORIES = [
    {
        "name": "News and Updated",
        "url": "#",
        "icon": "fa-newspaper",
        "order": 0,
        "submenu": NEWS_MENU,
    },
    {"name": "Top", "url": "#", "icon": "fa-star", "order": 1, "submenu": TOP_MENU},
    {
        "name": "Other Categories",
        "url": "#",
        "icon": "fa-ellipsis-h",
        "order": 3,
        "submenu": OTHER_MENU,
    },
]

# PLUGIN_DOCUMENTATION_MENU
PLUGIN_DOCUMENTATION_MENU = [
    {
        "name": "Publish a plugin",
        "url_name": "docs_publish",
        "order": 0,
    },
    {
        "name": "Approval process",
        "url_name": "docs_approval",
        "order": 1,
    },
    {
        "name": "FAQ",
        "url_name": "docs_faq",
        "order": 2,
    },
    {
        "name": "Security Scanning",
        "icon": "fa-shield-halved",
        "url": "#",
        "order": 3,
        "submenu": [
            {
                "name": "Overview",
                "url_name": "docs_security_scanning",
                "order": 0,
            },
            {
                "name": "Security Tools",
                "url_name": "docs_security_tools",
                "order": 1,
            },
            {
                "name": "Rules Reference",
                "url_name": "docs_security_rules",
                "order": 2,
            },
            {
                "name": "Rule Skipping",
                "url_name": "docs_security_skipping",
                "order": 3,
            },
            {
                "name": "Config Files",
                "url_name": "docs_security_config_files",
                "order": 4,
            },
            {
                "name": "Troubleshooting",
                "url_name": "docs_security_troubleshooting",
                "order": 5,
            },
        ],
    },
    {
        "name": "Migrate to QGIS 4",
        "url_name": "docs_migrate_qgis4",
        "order": 4,
    },
]

NAVIGATION_MENU = [
    {
        "name": "Home",
        "url": "/",
        "icon": "fa-house",
        "order": 0,
    },
    {
        "name": "All Plugins",
        "url": "/plugins/",
        "icon": "fa-plug",
        "order": 1,
    },
    {
        "name": "My Plugins",
        "url": "/plugins/my",
        "icon": "fa-user",
        "order": 2,
        "requires_login": True,
    },
    {
        "name": "Review",
        "url": "#",
        "icon": "fa-check",
        "order": 3,
        "submenu": REVIEW_MENU,
        "requires_staff": True,
    },
    {
        "name": "Categories",
        "url": "#",
        "icon": "fa-list",
        "order": 4,
        "submenu": PLUGINS_CATEGORIES,
    },
    {
        "name": "Metrics",
        "url": "https://plugins-analytics.qgis.org",
        "icon": "fa-chart-bar",
        "order": 5,
    },
    {
        "name": "Documentation",
        "url": "#",
        "icon": "fa-book",
        "order": 6,
        "submenu": PLUGIN_DOCUMENTATION_MENU,
    },
    {
        "name": "Admin",
        "url": "/admin/",
        "icon": "fa-tools",
        "order": 7,
        "requires_staff": True,
    },
]

# Local settings overrides
# Must be the last!
DJANGO_LOCAL_SETTINGS = os.environ.get("DJANGO_LOCAL_SETTINGS", "settings_local.py")


def apply_local_settings_override(namespace: dict[str, object]) -> bool:
    """Copy every upper-case name from the local settings file into namespace.

    DJANGO_LOCAL_SETTINGS may be a bare filename, resolved next to this module,
    or an absolute path, which is how a declarative deployment points at a file
    provisioned outside the source tree.

    Returns True when the file exists and was applied. A settings module that
    imports this one and assigns more values can call it again at its end, so
    the local file keeps the last word.
    """
    local_settings_path = Path(__file__).parent / DJANGO_LOCAL_SETTINGS
    if not local_settings_path.exists():
        return False

    spec = importlib.util.spec_from_file_location("settings_local", local_settings_path)
    override = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(override)
    for setting in dir(override):
        if setting.isupper():
            namespace[setting] = getattr(override, setting)
    return True


apply_local_settings_override(globals())
