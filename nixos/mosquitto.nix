{ config, lib, ... }:

let
  cfg = config.homelab.mosquitto;
  inherit (config.homelab) domain;
  certName = "narwal-mqtt.${domain}";
  certDir = config.security.acme.certs.${certName}.directory;
  zerossl = "https://acme.zerossl.com/v2/DV90";
  accountHash = builtins.substring 0 20 (
    builtins.hashString "sha256" (
      lib.concatStringsSep " " [
        zerossl
        config.security.acme.defaults.accountKeyType
        config.homelab.acmeEmail
      ]
    )
  );

  robotListener = port: settings: {
    inherit port;
    address = cfg.robotListenAddress;
    omitPasswordAuth = true;
    acl = [
      "user ${cfg.robotId}"
      "topic readwrite ${cfg.robotId}/#"
    ];
    settings = {
      allow_anonymous = true;
      certfile = "${certDir}/fullchain.pem";
      keyfile = "${certDir}/key.pem";
      max_connections = 4;
    }
    // settings;
  };
in
{
  options.homelab.mosquitto = {
    enable = lib.mkEnableOption "Mosquitto, which also stands in for the robot vacuum's cloud broker";
    robotId = lib.mkOption {
      type = lib.types.str;
      description = "Username and topic prefix the robot uses.";
    };
    robotAddress = lib.mkOption { type = lib.types.str; };
    robotListenAddress = lib.mkOption {
      type = lib.types.str;
      description = "Address the robot reaches the broker at.";
    };
    passwordFiles = {
      homeassistant = lib.mkOption { type = lib.types.path; };
      nodered = lib.mkOption { type = lib.types.path; };
    };
    zerosslEnv = lib.mkOption {
      type = lib.types.path;
      description = "Environment file that sets LEGO_EAB, LEGO_EAB_KID and LEGO_EAB_HMAC.";
    };
  };

  config = lib.mkIf cfg.enable {
    services.mosquitto = {
      enable = true;
      listeners = [
        {
          address = "127.0.0.1";
          port = 1883;
          users = lib.mapAttrs (_: passwordFile: {
            inherit passwordFile;
            acl = [ "readwrite #" ];
          }) cfg.passwordFiles;
        }
        (robotListener 8883 { })
        (robotListener 443 { protocol = "websockets"; })
      ];
    };

    security.acme.certs.${certName} = {
      server = zerossl;
      keyType = "rsa2048";
      dnsProvider = "cloudflare";
      credentialFiles.CLOUDFLARE_DNS_API_TOKEN_FILE = config.homelab.secrets.cloudflareApiToken;
      group = "mosquitto";
      reloadServices = [ "mosquitto.service" ];
    };

    systemd.services = {
      "acme-account-${accountHash}".serviceConfig.EnvironmentFile = cfg.zerosslEnv;
      mosquitto = {
        wants = [ "acme-${certName}.service" ];
        after = [
          "acme-${certName}.service"
          "network-online.target"
        ];
        serviceConfig = {
          AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
          CapabilityBoundingSet = lib.mkForce [ "CAP_NET_BIND_SERVICE" ];
          PrivateUsers = lib.mkForce false;
        };
      };
    };

    networking.firewall.extraInputRules = ''
      ip saddr ${cfg.robotAddress} ip daddr ${cfg.robotListenAddress} tcp dport { 443, 8883 } accept
    '';

    homelab.backup.paths = [ config.services.mosquitto.dataDir ];
  };
}
