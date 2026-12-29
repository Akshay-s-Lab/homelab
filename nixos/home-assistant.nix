{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.homeAssistant;
  dataDir = "/var/lib/home-assistant";
  matterDir = "/var/lib/matter-server";
  database = "home_assistant";
  matterUid = "1000";
in
{
  options.homelab.homeAssistant = {
    enable = lib.mkEnableOption "Home Assistant with its Matter server and database";
    googleServiceAccount = lib.mkOption {
      type = lib.types.path;
      description = "Service account key of the Google Assistant integration.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.postgresql = {
      enable = true;
      package = pkgs.postgresql_19;
      ensureDatabases = [ database ];
      ensureUsers = [
        {
          name = database;
          ensureDBOwnership = true;
        }
      ];
      authentication = lib.mkBefore ''
        local ${database} ${database} peer map=${database}
      '';
      identMap = ''
        ${database} root ${database}
      '';
    };

    hardware.bluetooth.enable = true;

    systemd.tmpfiles.rules = [
      "d ${dataDir} 0700 root root -"
      "d ${matterDir} 0700 ${matterUid} ${matterUid} -"
    ];

    virtualisation.oci-containers.containers = {
      home-assistant = {
        image = "ghcr.io/home-assistant/home-assistant:2026.12.4@sha256:c3df3045f5b54ba0d889fe0f584284fb0c0feb249e2cfd93c1908e831d6cbfea";
        environment = {
          TZ = "Asia/Kolkata";
          DATABASE_URL = "postgresql://${database}@/${database}?host=/run/postgresql";
        };
        volumes = [
          "${dataDir}:/config"
          "/run/postgresql:/run/postgresql"
          "/run/dbus:/run/dbus:ro"
          "${cfg.googleServiceAccount}:/secrets/google-assistant/service_account.json:ro"
        ];
        networks = [ "host" ];
        dependsOn = [ "matter-server" ];
        extraOptions = [
          "--cap-add=NET_ADMIN"
          "--cap-add=NET_RAW"
        ];
      };

      matter-server = {
        image = "ghcr.io/matter-js/matterjs-server:1.6.2@sha256:586a52ccca1f6818f852751c0df6668a5111fc25384bb24478a27b566b994dbb";
        user = "${matterUid}:${matterUid}";
        environment.STORAGE_PATH = "/data";
        volumes = [ "${matterDir}:/data" ];
        networks = [ "host" ];
        extraOptions = [
          "--cap-drop=ALL"
          "--read-only"
          "--security-opt=no-new-privileges"
        ];
      };
    };

    systemd.services = {
      podman-home-assistant = {
        after = [ "postgresql.target" ];
        requires = [ "postgresql.target" ];
      };
      podman-matter-server.preStart = lib.mkAfter "rm -f ${matterDir}/matter.lock";
    };

    networking.firewall.interfaces.${config.homelab.iotInterface} = {
      allowedUDPPorts = [ 5353 ];
      allowedUDPPortRanges = [
        {
          from = 32768;
          to = 60999;
        }
      ];
    };

    homelab = {
      sites.home-assistant.upstream = "http://127.0.0.1:8123";
      backup = {
        paths = [
          dataDir
          matterDir
        ];
        databases = [ database ];
      };
    };
  };
}
