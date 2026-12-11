# Packages nixpkgs does not carry at the version this project needs.
# Keep the versions in step with dockerize/docker/REQUIREMENTS.txt.
{
  fetchFromGitHub,
  lib,
  python,
}:

let
  ps = python.pkgs;

  # Pure Python wheels from PyPI need no build step.
  mkWheel =
    {
      pname,
      version,
      wheelName,
      tag,
      dist ? tag,
      hash,
      dependencies ? [ ],
      description,
      homepage,
      license,
    }:
    ps.buildPythonPackage {
      inherit pname version dependencies;
      format = "wheel";

      src = ps.fetchPypi {
        pname = wheelName;
        inherit version hash;
        format = "wheel";
        inherit dist;
        python = tag;
      };

      doCheck = false;

      meta = { inherit description homepage license; };
    };

  # Old setup.py projects build from an sdist or a git commit.
  mkSetuptools =
    {
      pname,
      version,
      src,
      dependencies ? [ ],
      description,
      homepage,
      license,
    }:
    ps.buildPythonPackage {
      inherit
        pname
        version
        src
        dependencies
        ;
      pyproject = true;
      build-system = [ ps.setuptools ];

      # Upstream tests need a configured Django project and a database.
      doCheck = false;

      meta = { inherit description homepage license; };
    };
in
rec {
  # nixpkgs carries 3.3, which declares Django up to 5.0.
  django-haystack = ps.django-haystack.overridePythonAttrs (_: rec {
    version = "3.4.0";
    src = ps.fetchPypi {
      pname = "django_haystack";
      inherit version;
      hash = "sha256-Eianyc4T4efq2KyD9uh7/vSZbxRu0klx/eeJYRWxxTA=";
    };
    doCheck = false;
  });

  # nixpkgs carries 65.16, which lacks ACCOUNT_SIGNUP_ENABLED and so leaves
  # local signup open. Docker resolves the newest 65.x.
  django-allauth = mkWheel {
    pname = "django-allauth";
    version = "65.23.1";
    wheelName = "django_allauth";
    tag = "py3";
    hash = "sha256-uF2/AiRSJDyqiI/TyuLgPWUfQnC3Uf6T8uG6yb+u0eY=";
    dependencies = [
      ps.asgiref
      ps.django
    ];
    description = "Authentication, registration and social accounts for Django";
    homepage = "https://allauth.org";
    license = lib.licenses.mit;
  };

  # pip installs it without the optional gibberish filter, which would hide
  # the hardcoded passwords the security scanner has to report.
  detect-secrets = ps.detect-secrets.overridePythonAttrs (old: {
    dependencies = lib.filter (dep: (dep.pname or "") != "gibberish-detector") old.dependencies;
    doCheck = false;
  });

  # nixpkgs carries 12.11, which declares Django up to 5.1.
  sorl-thumbnail = mkWheel {
    pname = "sorl-thumbnail";
    version = "13.5.0";
    wheelName = "sorl_thumbnail";
    tag = "py3";
    hash = "sha256-6JZdL2S9HuNjlRZBsPorDdNTXeOAVhFx+P4DyczCS2o=";
    dependencies = [ ps.pillow ];
    description = "Thumbnails for Django";
    homepage = "https://github.com/mariocesar/sorl-thumbnail";
    license = lib.licenses.bsd3;
  };

  django-bootstrap-pagination-forked = mkWheel {
    pname = "django-bootstrap-pagination-forked";
    version = "1.7.2";
    wheelName = "django_bootstrap_pagination_forked";
    tag = "py3";
    hash = "sha256-vvbp6YExWA3OK3U8Okomy2qQaL3mXepgRb11oswqPHE=";
    dependencies = [ ps.django ];
    description = "Render Django Page objects as Bootstrap pagination";
    homepage = "https://github.com/MarlonJD/django-bootstrap-pagination";
    license = lib.licenses.mit;
  };

  django-rest-multiple-models = mkWheel {
    pname = "django-rest-multiple-models";
    version = "2.1.3";
    wheelName = "django_rest_multiple_models";
    tag = "py3";
    hash = "sha256-D8sWZxUT5yYEeIFSewHWBuqNW9pkVFHx3a0fxqbrW98=";
    dependencies = [ ps.djangorestframework ];
    description = "Multiple model and queryset view for Django REST Framework";
    homepage = "https://github.com/Axiologue/DjangoRestMultipleModels";
    license = lib.licenses.mit;
  };

  django-taggit-autosuggest = mkWheel {
    pname = "django-taggit-autosuggest";
    version = "0.4.2";
    wheelName = "django_taggit_autosuggest";
    tag = "py3";
    hash = "sha256-58LW9RcI2UegmRBPlgdx+G2n0iT56XnHBWqkP/LZlYs=";
    dependencies = [ ps.django-taggit ];
    description = "Autosuggestions for django-taggit";
    homepage = "https://bitbucket.org/fabian/django-taggit-autosuggest";
    license = lib.licenses.mit;
  };

  rpc4django = mkWheel {
    pname = "rpc4django";
    version = "0.6.3";
    wheelName = "rpc4django";
    tag = "py2.py3";
    hash = "sha256-kFsHGbaoCx/t7oZ1iKiTdG0dpSvBGZ3U339+0b2IYJg=";
    dependencies = [
      ps.defusedxml
      ps.django
    ];
    description = "JSON-RPC and XML-RPC requests for Django";
    homepage = "https://github.com/rpc4django/rpc4django";
    license = lib.licenses.bsd3;
  };

  flake8-json = mkWheel {
    pname = "flake8-json";
    version = "24.4.0";
    wheelName = "flake8_json";
    tag = "py2.py3";
    hash = "sha256-qO2jq0TTp5yGF8vzUv48sT1R6L4ebh5R8a3hGxHByEk=";
    dependencies = [ ps.flake8 ];
    description = "JSON formatting reporter plugin for flake8";
    homepage = "https://github.com/pycqa/flake8-json";
    license = lib.licenses.mit;
  };

  sorl-thumbnail-serializer-field = mkWheel {
    pname = "sorl-thumbnail-serializer-field";
    version = "0.2.1";
    wheelName = "sorl_thumbnail_serializer_field";
    tag = "py2.py3";
    # PyPI files this wheel under the Python that built it.
    dist = "3.5";
    hash = "sha256-b0rbdX15jDzVVmaDM8g9wXkm3WvqQg3/KT+zXsFw4D4=";
    dependencies = [
      ps.djangorestframework
      sorl-thumbnail
    ];
    description = "Image serializer field for sorl-thumbnail and Django REST Framework";
    homepage = "https://github.com/dessibelle/sorl-thumbnail-serializer-field";
    license = lib.licenses.mit;
  };

  django-matomo = mkSetuptools {
    pname = "django-matomo";
    version = "0.1.6";
    src = ps.fetchPypi {
      pname = "django-matomo";
      version = "0.1.6";
      hash = "sha256-OBO46cYubJZJA0ZI0Q70E4JJxELXQZllGIDduBmlpCk=";
    };
    dependencies = [ ps.django ];
    description = "Matomo tracking code for Django templates";
    homepage = "https://github.com/mikbuch/django-matomo";
    # PyPI says BSD without a variant, and the sdist ships no licence text.
    license = lib.licenses.free;
  };

  django-preferences = mkSetuptools {
    pname = "django-preferences";
    version = "1.0.0";
    src = ps.fetchPypi {
      pname = "django-preferences";
      version = "1.0.0";
      hash = "sha256-FgHJMtour7Rkv8De1taTcdLGEIcKfyfIF2mlD42lIuk=";
    };
    dependencies = [ ps.django ];
    description = "App specific preferences set through the Django admin";
    homepage = "https://github.com/praekelt/django-preferences";
    license = lib.licenses.bsd3;
  };

  # PyPI only has a py2 wheel, so this builds from the sdist.
  django-sortable-listview = mkSetuptools {
    pname = "django-sortable-listview";
    version = "0.43";
    src = ps.fetchPypi {
      pname = "django-sortable-listview";
      version = "0.43";
      hash = "sha256-Z5GC3qb27+qll+2AewYeJH4NrF0HN0CrUXmZdGVc/vo=";
    };
    dependencies = [
      ps.django
      ps.six
    ];
    description = "Django ListView with sorting";
    homepage = "https://github.com/aptivate/django-sortable-listview";
    license = lib.licenses.mit;
  };

  django-taggit-templatetags = mkSetuptools {
    pname = "django-taggit-templatetags";
    version = "0.2.5";
    src = ps.fetchPypi {
      pname = "django-taggit-templatetags";
      version = "0.2.5";
      hash = "sha256-nF7qHW5PNQF2zchubL27Jrbv1ksitDyonK5jV6mvgp4=";
    };
    dependencies = [
      ps.django
      ps.django-taggit
      django-templatetag-sugar
    ];
    description = "Template tags for django-taggit";
    homepage = "https://github.com/feuervogel/django-taggit-templatetags";
    license = lib.licenses.bsd3;
  };

  # The two git forks below pin the same commits as REQUIREMENTS.txt.
  django-templatetag-sugar = mkSetuptools {
    pname = "django-templatetag-sugar";
    version = "1.0";
    src = fetchFromGitHub {
      owner = "metamatik";
      repo = "django-templatetag-sugar";
      rev = "33bc10cc560521f7932c66e677b32276e4ad6915";
      hash = "sha256-jX0NW6n6zqr9Kyp6J5MJ5CMMZwICCPLJ8L0X23NLLvk=";
    };
    dependencies = [ ps.django ];
    description = "Library that makes Django template tags easier to write";
    homepage = "https://github.com/metamatik/django-templatetag-sugar";
    license = lib.licenses.bsd3;
  };

  django-simplemenu = mkSetuptools {
    pname = "django-simplemenu";
    version = "0.1.0";
    src = fetchFromGitHub {
      owner = "Xpirix";
      repo = "django-simplemenu";
      rev = "687ba03e73fc24b2338a3ce8390104a4b047ea0f";
      hash = "sha256-N+95Lm9dE1krLwF61iWGY2BODTYlKTk5RhN9qyTN+mE=";
    };
    dependencies = [ ps.django ];
    description = "Ordered Django menus linking to model instances, views or URLs";
    homepage = "https://github.com/Xpirix/django-simplemenu";
    license = lib.licenses.bsd3;
  };
}
