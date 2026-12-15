{
  perSystem =
    {
      geoEnv,
      lib,
      pkgs,
      postgresql,
      pythonEnv,
      self',
      ...
    }:

    let
      qgis-plugins = self'.packages.qgis-plugins;

      # MaxMind's own test data. Bump with: nix store prefetch-file <url>
      geoipDb = pkgs.fetchurl {
        url =
          "https://raw.githubusercontent.com/maxmind/MaxMind-DB/"
          + "d1551916cff0712d12ff602c309234471b0402a2/test-data/GeoLite2-City-Test.mmdb";
        hash = "sha256-i2tJg8DWxh0pP22koB8DfCK3xEV2IeZCiSINyGzSUG8=";
      };
    in

    {
      checks = {
        django-tests = pkgs.runCommand "django-tests" (
          geoEnv
          // {
            nativeBuildInputs = [
              postgresql
              pythonEnv
            ];

            app = qgis-plugins;
            inherit geoipDb;
          }
        ) (builtins.readFile ../tests/django-tests.sh);
      }
      # A virtual machine needs KVM, so this one cannot run on darwin.
      // lib.optionalAttrs pkgs.stdenv.hostPlatform.isLinux {
        nixos-service = pkgs.testers.runNixOSTest (
          import ../tests/nixos-service.nix { inherit geoipDb postgresql qgis-plugins; }
        );
      }
      // lib.optionalAttrs (self'.packages ? qgis-plugins-qt6-worker) {
        qt6-tests =
          let
            qt6Worker = self'.packages.qgis-plugins-qt6-worker;
          in
          pkgs.runCommand "qt6-tests" {
            nativeBuildInputs = [ qt6Worker.pythonEnv ];
            src = ../../qt6-validator;
            PYQT5_TO_PYQT6 = lib.getExe qt6Worker.checker;
            CELERY_BROKER_URL = "memory://";
          } (builtins.readFile ../tests/qt6-tests.sh);
      };
    };
}
