{ config, lib, ... }:

let
  brokerAddress = "192.168.10.35";
  secretPath = name: config.sops.secrets.${name}.path;
in
{
  options.homelab.secretsDir = lib.mkOption {
    type = lib.types.path;
    description = "Folder of sops-encrypted files, named as listed in sops.secrets below.";
  };

  config = {
    sops.secrets =
      lib.genAttrs
        [
          "authentik-outpost-token"
          "cloudflare-api-token"
          "google-assistant.json"
          "home-vpn-api-key.pem"
          "home-vpn-github-token"
          "home-vpn-router-key"
          "home-vpn.json"
          "mosquitto-homeassistant"
          "mosquitto-nodered"
          "rclone.conf"
          "restic-password"
          "tunnel-credentials.json"
          "zerossl.env"
        ]
        (name: {
          sopsFile = config.homelab.secretsDir + "/${name}";
          format = "binary";
        });

    sops.templates."authentik-outpost.env" = {
      content = "AUTHENTIK_TOKEN=${config.sops.placeholder.authentik-outpost-token}\n";
      restartUnits = [ "podman-authentik-outpost.service" ];
    };

    homelab = {
      interface = "management";
      iotInterface = "iot";
      listenAddresses = [
        "127.0.0.1"
        config.homelab.address
      ];

      secrets = {
        cloudflareApiToken = secretPath "cloudflare-api-token";
        authentikOutpostEnv = config.sops.templates."authentik-outpost.env".path;
        tunnelCredentials = secretPath "tunnel-credentials.json";
      };

      alerts.enable = true;

      homeVpn = {
        enable = true;
        routerHostKey = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIN8EsjCDMbTnEwI9ScNqTtF74RaKKaQGZGeUhc2HY5i+";
        settingsFile = secretPath "home-vpn.json";
        apiKeyFile = secretPath "home-vpn-api-key.pem";
        routerKeyFile = secretPath "home-vpn-router-key";
        githubTokenFile = secretPath "home-vpn-github-token";
      };

      homeAssistant = {
        enable = true;
        googleServiceAccount = secretPath "google-assistant.json";
      };

      nodeRed.enable = true;

      mosquitto = {
        enable = true;
        robotId = "/hEA7OEshlx/6430398efcad4c54b980592238d638cb";
        robotAddress = "192.168.10.239";
        robotListenAddress = brokerAddress;
        passwordFiles = {
          homeassistant = secretPath "mosquitto-homeassistant";
          nodered = secretPath "mosquitto-nodered";
        };
        zerosslEnv = secretPath "zerossl.env";
      };

      backup = {
        enable = true;
        repository = "rclone:gdrive:${lib.toLower config.networking.hostName}";
        rcloneConfigFile = secretPath "rclone.conf";
        passwordFile = secretPath "restic-password";
      };
    };

    systemd.network.networks."30-iot".address = [ "${brokerAddress}/24" ];
  };
}
