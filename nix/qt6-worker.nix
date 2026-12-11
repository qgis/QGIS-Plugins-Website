# The Qt6 check worker: Celery on the qt6 queue, running pyqgis4-checker. It is
# its own package, so QGIS stays out of the site's closure.
{
  lib,
  makeWrapper,
  pyqgis4-checker,
  python,
  stdenvNoCC,
}:

let
  pythonEnv = python.withPackages (ps: [ ps.celery ]);
in
stdenvNoCC.mkDerivation {
  pname = "qgis-plugins-qt6-worker";
  version = lib.fileContents ../qgis-app/.version;

  src = lib.fileset.toSource {
    root = ../qt6-validator;
    fileset = lib.fileset.difference ../qt6-validator ../qt6-validator/tests;
  };

  nativeBuildInputs = [ makeWrapper ];

  dontConfigure = true;
  dontBuild = true;

  # qt6-validator has its own top-level "plugins" package, so PYTHONPATH holds
  # this folder only, never the site's.
  installPhase = ''
    runHook preInstall

    appdir=$out/share/qgis-plugins-qt6-worker
    mkdir -p "$appdir" $out/bin
    cp -r . "$appdir"

    makeWrapper ${lib.getExe' pythonEnv "celery"} $out/bin/qgis-plugins-qt6-worker \
      --add-flags "--workdir $appdir --app plugins worker --queues qt6" \
      --set PYTHONPATH "$appdir" \
      --set-default PYQT5_TO_PYQT6 ${lib.getExe pyqgis4-checker}

    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck

    export HOME=$TMPDIR
    CELERY_BROKER_URL=memory:// $out/bin/qgis-plugins-qt6-worker --help >/dev/null

    runHook postInstallCheck
  '';

  passthru = {
    inherit pythonEnv;
    checker = pyqgis4-checker;
  };

  meta = {
    description = "Qt6 compatibility check worker for plugins.qgis.org";
    homepage = "https://github.com/qgis/QGIS-Plugins-Website";
    mainProgram = "qgis-plugins-qt6-worker";
    platforms = lib.platforms.linux;
  };
}
