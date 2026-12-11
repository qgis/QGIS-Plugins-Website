# The versions everything else builds on, and the only place that names them.
# The other parts receive these as module arguments.
{
  perSystem =
    { inputs', pkgs, ... }:

    let
      python = pkgs.python313;
    in

    {
      _module.args = {
        inherit python;

        # The checker builds on Linux only, so the Qt6 parts are Linux only.
        pyqgis4-checker =
          if pkgs.stdenv.hostPlatform.isLinux then inputs'.pyqgis4-checker.packages.default else null;

        pythonEnv = pkgs.callPackage ../python.nix { inherit python; };

        nodejs = pkgs.nodejs_22;

        postgresql = pkgs.postgresql_16.withPackages (ps: [ ps.postgis ]);

        geoEnv = import ../geo-env.nix {
          inherit (pkgs)
            gdal
            geos
            proj
            stdenv
            ;
        };
      };
    };
}
