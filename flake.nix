{
  description = "QGIS Plugins development environment and application package";

  inputs = {
    # nixpkgs is pinned centrally for every QGIS repository. Bump it there.
    nixpkgs-version = {
      url = "github:QGIS/qgis-nixpkgs-version";
      # This project does not use nixpkgs-unstable.
      inputs.nixpkgs-unstable.follows = "";
    };

    nixpkgs.follows = "nixpkgs-version/nixpkgs-26-05";

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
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
