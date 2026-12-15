# The development stack, run by `dev` in the shell or by `nix run .#dev`. It sets
# up the shell's environment, then moves to the project root so paths resolve.
{
  devEnv,
  fetchGeoip,
  lib,
  postgresql,
  scripts,
  ...
}:

{
  cli.preHook = ''
    ${lib.concatLines (lib.mapAttrsToList (n: v: "export ${n}=${lib.escapeShellArg v}") devEnv)}
    ${builtins.readFile ./scripts/dev-env.sh}
    ${builtins.readFile ./scripts/require-checkout.sh}
    cd "$PROJECT_ROOT"
  '';

  settings.processes = {
    db = {
      command = scripts.db;
      readiness_probe = {
        exec.command = "${postgresql}/bin/pg_isready --quiet";
        period_seconds = 2;
        failure_threshold = 30;
      };
      # SIGINT is PostgreSQL's fast shutdown. SIGTERM waits for clients to leave.
      shutdown.signal = 2;
    };

    db-init = {
      command = scripts.db-init;
      depends_on.db.condition = "process_healthy";
    };

    # Nothing waits for this, so an offline start still serves pages. Plugin
    # downloads fail until the database is in place.
    geoip = {
      command = fetchGeoip;
      availability.restart = "no";
    };

    migrate = {
      command = "${scripts.manage}/bin/manage migrate --noinput";
      depends_on.db-init.condition = "process_completed_successfully";
    };

    worker = {
      command = scripts.celery-worker;
      depends_on.migrate.condition = "process_completed_successfully";
    };

    # "compiled" matches a finished build cycle with or without warnings,
    # which is when webpack-stats.json exists.
    webpack = {
      command = scripts.webpack-watch;
      ready_log_line = "compiled";
    };

    django = {
      command = scripts.runserver;
      depends_on = {
        migrate.condition = "process_completed_successfully";
        webpack.condition = "process_log_ready";
      };
    };
  }
  # The Qt6 check runs on Linux only, like the checker it calls.
  // lib.optionalAttrs (scripts ? qt6-worker) {
    qt6-worker.command = scripts.qt6-worker;
  };
}
