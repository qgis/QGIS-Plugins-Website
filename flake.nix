{
  description = "QGIS Plugins development environment and application package";

  inputs = {
    # nixpkgs is pinned centrally for every QGIS repository. Bump it there.
    nixpkgs-version.url = "github:QGIS/qgis-nixpkgs-version";

    nixpkgs.follows = "nixpkgs-version/nixpkgs-26-05";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    # The Qt6 check. It takes QGIS 4 from nixpkgs-version's nixpkgs-unstable.
    pyqgis4-checker = {
      url = "github:Xpirix/pyqgis4-checker/nix_flake_environment";
      inputs = {
        nixpkgs-version.follows = "nixpkgs-version";
        flake-parts.follows = "flake-parts";
      };
    };

    process-compose-flake = {
      url = "github:Platonic-Systems/process-compose-flake";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:

    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-darwin"
      ];

      imports = [
        inputs.treefmt-nix.flakeModule

        ./nix/flake/checks.nix
        ./nix/flake/formatter.nix
        ./nix/flake/packages.nix
        ./nix/flake/shells.nix
        ./nix/flake/toolchain.nix
      ];
    };
}
