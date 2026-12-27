{
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.homelab.alerts;
in
{
  options.homelab.alerts = {
    enable = lib.mkEnableOption "phone alerts through Home Assistant when a service fails";
    url = lib.mkOption {
      type = lib.types.str;
      default = "http://127.0.0.1:8123/api/webhook/homelab-alert";
      description = "Home Assistant webhook that receives the alerts.";
    };
    ignoredServices = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ ];
      description = "Services whose failures are not worth an alert.";
    };
    command = lib.mkOption {
      type = lib.types.package;
      readOnly = true;
      description = "Program that sends its first argument as an alert.";
      default = pkgs.writeShellApplication {
        name = "homelab-alert";
        runtimeInputs = [ pkgs.curl ];
        text = ''
          curl --fail --silent --show-error \
            --retry 20 --retry-delay 15 --retry-all-errors \
            --data-urlencode "message=$1" \
            ${cfg.url}
        '';
      };
    };
  };

  config = lib.mkIf cfg.enable {
    systemd.services."homelab-alert@" = {
      description = "Alert that %i failed";
      unitConfig = {
        StartLimitIntervalSec = "1h";
        StartLimitBurst = 1;
      };
      serviceConfig = {
        Type = "oneshot";
        DynamicUser = true;
        ExecStart = "${lib.getExe cfg.command} \"%i failed on %H\"";
      };
    };

    systemd.packages = [
      (pkgs.writeTextDir "etc/systemd/system/service.d/alert.conf" ''
        [Unit]
        OnFailure=homelab-alert@%p.service
      '')
    ]
    ++ map (name: pkgs.writeTextDir "etc/systemd/system/${name}.service.d/alert.conf" "") (
      [ "homelab-alert@" ] ++ cfg.ignoredServices
    );
  };
}
