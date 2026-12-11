# Webpack bundles, built from the committed qgis-app/package-lock.json.
{
  lib,
  buildNpmPackage,
  nodejs,
}:

buildNpmPackage {
  pname = "qgis-plugins-static";
  version = lib.fileContents ../qgis-app/.version;

  # buildNpmPackage would otherwise default to pkgs.nodejs. Use the same Node
  # as the devShell.
  inherit nodejs;

  src = lib.fileset.toSource {
    root = ../qgis-app;
    fileset = lib.fileset.unions [
      ../qgis-app/package.json
      ../qgis-app/package-lock.json
      ../qgis-app/webpack.config.js
      ../qgis-app/static
    ];
  };

  # Update with: nix run nixpkgs#prefetch-npm-deps -- qgis-app/package-lock.json
  npmDepsHash = "sha256-96e+JUVmgpXMxj4QuZwv8hFLsJYKSkiuVwVpPOXPu4c=";

  # "npm run build" is webpack --mode production.
  npmBuildScript = "build";

  # A build-only asset pipeline, not an installable npm package.
  dontNpmInstall = true;

  installPhase = ''
    runHook preInstall

    mkdir -p $out/bundles
    cp -r static/bundles/. $out/bundles/
    cp webpack-stats.json $out/webpack-stats.json

    runHook postInstall
  '';

  meta = {
    description = "Compiled webpack bundles for the QGIS Plugins website";
  };
}
