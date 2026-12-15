# Runs the closure under a real systemd. nginx and ACME stay out on purpose,
# because the infrastructure's qgis.djangoApp module owns them.
{
  geoipDb,
  postgresql,
  qgis-plugins,
}:

let
  database = "qgisplugins";
  stateDir = "/var/lib/qgis-plugins";

  serviceEnvironment = {
    DEBUG = "False";
    DOMAIN_NAME = "127.0.0.1";
    DB_NAME = database;
    DB_USER = database;
    DB_HOST = "/run/postgresql";
    MEDIA_ROOT = "${stateDir}/media";
    STATIC_ROOT = "${stateDir}/static";
    HAYSTACK_WHOOSH_PATH = "${stateDir}/search/whoosh_index";
    GEOIP_PATH = "${stateDir}/geoip";
    SECRET_KEY = "nixos-service-test-only";
    # A host runs RabbitMQ and a worker. This test checks the web side only.
    BROKER_URL = "memory://";
    # Absent here. On a host it carries the secrets.
    DJANGO_LOCAL_SETTINGS = "${stateDir}/settings_local.py";
  };
in
{
  name = "qgis-plugins-service";

  nodes.machine =
    { pkgs, ... }:
    {
      # PostgreSQL and uWSGI together need more than the default.
      virtualisation.memorySize = 2048;

      services.postgresql = {
        enable = true;
        package = postgresql;
        initialScript = pkgs.writeText "postgis.sql" ''
          \c template1
          CREATE EXTENSION postgis;
        '';
        ensureDatabases = [ database ];
        ensureUsers = [
          {
            name = database;
            ensureDBOwnership = true;
          }
        ];
      };

      users.users.${database} = {
        isSystemUser = true;
        group = database;
      };
      users.groups.${database} = { };

      systemd.services.qgis-plugins-migrate = {
        description = "QGIS Plugins database migration";
        wantedBy = [ "multi-user.target" ];
        requires = [ "postgresql.target" ];
        after = [ "postgresql.target" ];
        environment = serviceEnvironment;
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = database;
          StateDirectory = "qgis-plugins";
        };
        script = ''
          mkdir -p ${stateDir}/media
          install -D --mode=0644 ${geoipDb} ${stateDir}/geoip/GeoLite2-City.mmdb
          ${qgis-plugins}/bin/${qgis-plugins.manageProgram} migrate --noinput
          ${qgis-plugins}/bin/${qgis-plugins.manageProgram} collectstatic --noinput
        '';
      };

      systemd.services.qgis-plugins = {
        description = "QGIS Plugins";
        wantedBy = [ "multi-user.target" ];
        requires = [ "qgis-plugins-migrate.service" ];
        after = [ "qgis-plugins-migrate.service" ];
        environment = serviceEnvironment;
        serviceConfig = {
          User = database;
          StateDirectory = "qgis-plugins";
          # Two workers, not the 16 the shipped ini asks for.
          ExecStart = ''
            ${qgis-plugins}/bin/${qgis-plugins.uwsgiProgram} \
              --ini ${qgis-plugins.uwsgiIni} \
              --http-socket 127.0.0.1:8000 \
              --need-app \
              --workers 2 \
              --cheaper 1
          '';
        };
      };
    };

  # The home page reads the database, the templates and webpack-stats.json.
  testScript = ''
    machine.wait_for_unit("qgis-plugins-migrate.service")
    machine.wait_for_unit("qgis-plugins.service")
    machine.wait_for_open_port(8000)

    page = machine.succeed("curl --fail --silent http://127.0.0.1:8000/")
    assert "<title>QGIS Plugins</title>" in page, "the home page did not render"
    assert "/static/bundles/main." in page, "the page links no webpack bundle"
  '';
}
