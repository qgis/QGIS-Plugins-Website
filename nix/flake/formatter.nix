# `nix fmt`. Python stays with flake8 in CI and black and isort in pre-commit.
{
  perSystem = {
    treefmt = {
      projectRootFile = "flake.nix";

      programs = {
        nixfmt.enable = true;
        shfmt.enable = true;
        # The repository indents shell with four spaces.
        shfmt.indent_size = 4;
      };

      # Pre-existing scripts that predate any formatter here.
      settings.global.excludes = [
        "dockerize/*.sh"
        "dockerize/scripts/*.sh"
        "dockerize/sites-enabled/docker-entrypoint.sh"
        "list-vscode-extensions.sh"
        "playwright/**"
        "vscode.sh"
      ];
    };
  };
}
