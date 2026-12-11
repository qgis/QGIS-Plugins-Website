# The deployable application: manage.py, Celery and uWSGI wrappers.
{
  lib,
  stdenv,
  makeWrapper,
  uwsgi,
  geoEnv,
  python,
  pythonEnv,
  staticAssets,
}:

let
  # The security scanner runs bandit, detect-secrets and flake8 as programs.
  commonFlags = lib.concatStringsSep " " (
    [
      "--prefix PATH : ${pythonEnv}/bin"
      "--set-default DJANGO_SETTINGS_MODULE settings_docker"
    ]
    ++ lib.mapAttrsToList (n: v: "--set ${n} ${v}") geoEnv
  );

  # uWSGI embeds its own interpreter, so the application's dependencies go on
  # PYTHONPATH in the wrapper below rather than into this build.
  uwsgiWithPython = uwsgi.override {
    plugins = [ "python3" ];
    python3 = python;
  };

  # Local state that a path: evaluation would otherwise copy into the
  # world-readable store. settings_local.py can hold secrets.
  localState = lib.fileset.unions (
    map lib.fileset.maybeMissing [
      ../qgis-app/node_modules
      ../qgis-app/settings_local.py
      ../qgis-app/static/bundles
      ../qgis-app/static/cache
      ../qgis-app/static_media
      ../qgis-app/webpack-stats.json
      ../qgis-app/whoosh_index
    ]
  );
in
stdenv.mkDerivation {
  pname = "qgis-plugins";
  version = lib.fileContents ../qgis-app/.version;

  # Only the Django project. Dependencies come from pythonEnv, the bundles from
  # staticAssets, and uploads and the search index from the deployment's state.
  src = lib.fileset.toSource {
    root = ../.;
    fileset = lib.fileset.difference ../qgis-app localState;
  };

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;

  installPhase = ''
    runHook preInstall

    appdir=$out/share/qgis-plugins/qgis-app
    mkdir -p "$(dirname "$appdir")"
    cp -r qgis-app "$appdir"

    # settings_docker.py looks for the stats file next to itself, and the
    # bundles sit inside STATICFILES_DIRS so collectstatic picks them up.
    mkdir -p "$appdir/static/bundles"
    cp -r ${staticAssets}/bundles/. "$appdir/static/bundles/"
    cp ${staticAssets}/webpack-stats.json "$appdir/webpack-stats.json"

    mkdir -p $out/bin

    makeWrapper ${pythonEnv}/bin/python $out/bin/qgis-plugins-manage \
      --add-flags "$appdir/manage.py" \
      --prefix PYTHONPATH : "$appdir" \
      ${commonFlags}

    # Takes the Celery subcommand, for example: qgis-plugins-celery worker
    makeWrapper ${pythonEnv}/bin/celery $out/bin/qgis-plugins-celery \
      --add-flags "--workdir $appdir --app plugins" \
      --prefix PYTHONPATH : "$appdir" \
      ${commonFlags}

    makeWrapper ${uwsgiWithPython}/bin/uwsgi $out/bin/qgis-plugins-uwsgi \
      --prefix PYTHONPATH : "$appdir" \
      --prefix PYTHONPATH : "${pythonEnv}/${python.sitePackages}" \
      ${commonFlags} \
      --chdir "$appdir"

    runHook postInstall
  '';

  # Catches import errors at build time rather than on the deployment host.
  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    export HOME=$TMPDIR
    export SECRET_KEY=install-check-only
    export MEDIA_ROOT=$TMPDIR/media
    export STATIC_ROOT=$TMPDIR/static
    export HAYSTACK_WHOOSH_PATH=$TMPDIR/search/whoosh_index
    mkdir -p "$MEDIA_ROOT" "$STATIC_ROOT"

    $out/bin/qgis-plugins-manage check
    $out/bin/qgis-plugins-celery --version >/dev/null
    $out/bin/qgis-plugins-uwsgi --version >/dev/null

    runHook postInstallCheck
  '';

  # Facts a deployment would otherwise hardcode. Reading them off the
  # derivation stops several host configurations drifting apart.
  passthru = {
    manageProgram = "qgis-plugins-manage";
    celeryProgram = "qgis-plugins-celery";
    uwsgiProgram = "qgis-plugins-uwsgi";

    wsgiModule = "wsgi";
    settingsModule = "settings_docker";

    uwsgiIni = ./uwsgi.ini;

    # Build on its own with: nix build .#qgis-plugins.staticAssets
    inherit staticAssets;
  };

  meta = {
    description = "QGIS Plugins, the Django application behind plugins.qgis.org";
    homepage = "https://github.com/qgis/QGIS-Plugins-Website";
    mainProgram = "qgis-plugins-uwsgi";
  };
}
