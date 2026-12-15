{ inputs, ... }:

{
  perSystem =
    {
      geoEnv,
      lib,
      nodejs,
      pkgs,
      postgresql,
      pythonEnv,
      self',
      ...
    }:

    let
      inherit (self'.packages) fetchGeoip;

      # Linux only, like the checker it runs.
      qt6Worker = self'.packages.qgis-plugins-qt6-worker or null;

      mkDevScript =
        name: runtimeInputs:
        pkgs.writeShellApplication {
          inherit name runtimeInputs;
          text =
            builtins.readFile ../scripts/require-dev-shell.sh + builtins.readFile (../scripts + "/${name}.sh");
        };

      djangoTools = [
        pythonEnv
        pkgs.git
        postgresql
      ];

      # To add a helper, write nix/scripts/<name>.sh and add a line here.
      scripts = lib.mapAttrs mkDevScript (
        {
          celery-worker = djangoTools;
          db = [
            postgresql
            pkgs.coreutils
          ];
          db-init = [ postgresql ];
          db-reset = djangoTools;
          db-restore = djangoTools ++ [ pkgs.coreutils ];
          dev-help = [ pkgs.coreutils ];
          manage = djangoTools;
          runserver = djangoTools;
          tests = djangoTools;
          webpack-watch = djangoTools ++ [ nodejs ];
        }
        // lib.optionalAttrs (qt6Worker != null) {
          qt6-worker = [
            qt6Worker.pythonEnv
            pkgs.coreutils
          ];
        }
      );

      devEnv =
        geoEnv
        // {
          # What nix/scripts/require-dev-shell.sh looks for.
          QGISPLUGINS_DEV_SHELL = "1";

          DJANGO_SETTINGS_MODULE = "settings_nix";

          PGDATABASE = "qgisplugins";
        }
        // lib.optionalAttrs (qt6Worker != null) {
          PYQT5_TO_PYQT6 = lib.getExe qt6Worker.checker;
        };

      devStack = (import inputs.process-compose-flake.lib { inherit pkgs; }).makeProcessCompose {
        name = "dev";
        modules = [
          ../dev-stack.nix
          {
            _module.args = {
              inherit
                devEnv
                fetchGeoip
                postgresql
                scripts
                ;
            };
          }
        ];
      };
    in

    {
      apps.dev = {
        type = "app";
        program = lib.getExe devStack;
        meta.description = "Start the database, webpack, the Celery workers and the development server";
      };

      devShells.default = pkgs.mkShell (
        devEnv
        // {
          packages = [
            pythonEnv
            postgresql
            nodejs
            pkgs.gdal
            pkgs.geos
            pkgs.proj
            pkgs.libmaxminddb
            pkgs.pre-commit
            pkgs.git

            devStack
            fetchGeoip
          ]
          ++ builtins.attrValues scripts;

          shellHook = builtins.readFile ../scripts/dev-env.sh + builtins.readFile ../scripts/shell-hook.sh;
        }
      );
    };
}
