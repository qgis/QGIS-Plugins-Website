{
  perSystem =
    {
      geoEnv,
      lib,
      nodejs,
      pkgs,
      pyqgis4-checker,
      python,
      pythonEnv,
      ...
    }:

    let
      staticAssets = pkgs.callPackage ../static-assets.nix { inherit nodejs; };

      # A package, not only a dev helper: the MaxMind database cannot ship in
      # the closure, so a deployment fetches it too.
      fetchGeoip = pkgs.writeShellApplication {
        name = "fetch-geoip";
        runtimeInputs = [
          pkgs.curl
          pkgs.coreutils
          pkgs.git
        ];
        text = builtins.readFile ../scripts/fetch-geoip.sh;
      };

      qgis-plugins = pkgs.callPackage ../package.nix {
        inherit
          geoEnv
          python
          pythonEnv
          staticAssets
          ;
      };
    in

    {
      packages = {
        inherit qgis-plugins fetchGeoip;
        default = qgis-plugins;
      }
      // lib.optionalAttrs (pyqgis4-checker != null) {
        qgis-plugins-qt6-worker = pkgs.callPackage ../qt6-worker.nix {
          inherit pyqgis4-checker python;
        };
      };
    };
}
