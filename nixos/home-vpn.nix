{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.homeVpn;
in
{
  options.homelab.homeVpn = {
    enable = lib.mkEnableOption "repair of the Oracle VPN when the home address changes";
    router = lib.mkOption {
      type = lib.types.str;
      default = "root@192.168.20.1";
    };
    routerHostKey = lib.mkOption {
      type = lib.types.str;
      description = "Public SSH host key of the router.";
    };
    settingsFile = lib.mkOption {
      type = lib.types.path;
      description = "JSON list with the Oracle account, tunnels and shared secret per tenancy.";
    };
    apiKeyFile = lib.mkOption { type = lib.types.path; };
    routerKeyFile = lib.mkOption { type = lib.types.path; };
    githubTokenFile = lib.mkOption {
      type = lib.types.nullOr lib.types.path;
      default = null;
      description = "Token that can start workflows in the cloudlab repository.";
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services.home-vpn = {
      description = "Repair the Oracle VPN after a change of the home address";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      path = [ pkgs.openssh ];
      restartIfChanged = false;
      environment = {
        ROUTER = cfg.router;
        ROUTER_KNOWN_HOSTS = pkgs.writeText "router-known-hosts" "${lib.last (lib.splitString "@" cfg.router)} ${cfg.routerHostKey}\n";
      };
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        StateDirectory = "home-vpn";
        LoadCredential = [
          "settings:${cfg.settingsFile}"
          "api-key:${cfg.apiKeyFile}"
          "router-key:${cfg.routerKeyFile}"
        ]
        ++ lib.optional (cfg.githubTokenFile != null) "github-token:${cfg.githubTokenFile}";
        ExecStart = "${
          pkgs.python3.withPackages (python: [ python.oci ])
        }/bin/python ${./home-vpn/repair.py}";
        TimeoutStartSec = "5m";
      };
    };

    systemd.timers.home-vpn = {
      wantedBy = [ "timers.target" ];
      timerConfig = {
        OnBootSec = "30s";
        OnUnitInactiveSec = "30s";
        AccuracySec = "1s";
      };
    };
  };
}
