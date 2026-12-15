# Keep the package list in sync with dockerize/docker/REQUIREMENTS.txt.
{
  callPackage,
  python,
}:

let
  extraPackages = callPackage ./python-packages.nix { inherit python; };
in
python.withPackages (ps: [
  # Framework
  ps.django

  # Database
  ps.psycopg2

  # Background tasks
  ps.celery

  # Authentication, local, LDAP and social
  ps.cryptography
  extraPackages.django-allauth
  ps.django-auth-ldap
  ps.oauthlib
  ps.pyjwt
  ps.python-ldap

  # REST API
  ps.djangorestframework
  ps.djangorestframework-simplejwt
  ps.drf-yasg

  # Search
  ps.whoosh

  # Downloads per country
  ps.geoip2

  # Images
  ps.pillow

  # Django add-ons available in nixpkgs
  ps.django-annoying
  ps.django-debug-toolbar
  ps.django-extensions
  ps.django-taggit
  ps.django-tinymce
  ps.django-webpack-loader

  # Content, HTTP and monitoring
  ps.beautifulsoup4
  ps.feedparser
  ps.markdown
  ps.pytz
  ps.requests
  ps.sentry-sdk
  ps.urllib3

  # The security scanner runs these as programs
  ps.bandit
  extraPackages.detect-secrets
  ps.flake8
  extraPackages.flake8-json

  # Tests
  ps.freezegun

  # Built in python-packages.nix, because nixpkgs lacks them or ships an older line
  extraPackages.django-bootstrap-pagination-forked
  extraPackages.django-haystack
  extraPackages.django-matomo
  extraPackages.django-preferences
  extraPackages.django-rest-multiple-models
  extraPackages.django-simplemenu
  extraPackages.django-sortable-listview
  extraPackages.django-taggit-autosuggest
  extraPackages.django-taggit-templatetags
  extraPackages.django-templatetag-sugar
  extraPackages.rpc4django
  extraPackages.sorl-thumbnail
  extraPackages.sorl-thumbnail-serializer-field
])
