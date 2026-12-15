import ast
import os

import ldap
from django_auth_ldap.config import GroupOfNamesType, LDAPSearch

ldap.set_option(ldap.OPT_X_TLS_REQUIRE_CERT, ldap.OPT_X_TLS_NEVER)

# Keep ModelBackend around for per-user permissions and maybe a local superuser.
AUTHENTICATION_BACKENDS = (
    "django.contrib.auth.backends.ModelBackend",
    "django.contrib.auth.backends.RemoteUserBackend",
    "allauth.account.auth_backends.AuthenticationBackend",
)

if ast.literal_eval(os.environ.get("ENABLE_LDAP", "False")):
    AUTHENTICATION_BACKENDS = (
        "django_auth_ldap.backend.LDAPBackend",
    ) + AUTHENTICATION_BACKENDS
    # Baseline configuration.
    AUTH_LDAP_SERVER_URI = "ldaps://ldap.osgeo.org"


AUTH_LDAP_USER_DN_TEMPLATE = "uid=%(user)s,ou=People,dc=osgeo,dc=org"

# Populate the Django user from the LDAP directory.
AUTH_LDAP_USER_ATTR_MAP = {
    "first_name": "givenName",
    "last_name": "sn",
    "email": "mail",
}
# Cache group memberships for an hour to minimize LDAP traffic.
#
# django-auth-ldap 5 removed AUTH_LDAP_CACHE_GROUPS and
# AUTH_LDAP_GROUP_CACHE_TIMEOUT; AUTH_LDAP_CACHE_TIMEOUT replaces both, and it
# defaults to 0 (caching off). The old names are not errors, they are simply
# ignored, so leaving them would silently send every permission check to
# ldap.osgeo.org.
#
# Note this only bites once a real cache backend is configured: settings.py
# still uses DummyCache, so nothing is cached today either way.
AUTH_LDAP_CACHE_TIMEOUT = 3600

AUTH_LDAP_CONNECTION_OPTIONS = {
    ldap.OPT_NETWORK_TIMEOUT: 5,
    ldap.OPT_TIMEOUT: 10,
}
