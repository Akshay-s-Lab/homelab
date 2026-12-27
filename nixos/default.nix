{ lib, ... }:

{
  imports = [
    ./alerts.nix
    ./authentik-outpost.nix
    ./backup.nix
    ./bluebubbles.nix
    ./home-assistant.nix
    ./home-vpn.nix
    ./home.nix
    ./ingress.nix
    ./mosquitto.nix
    ./node-red.nix
    ./openspeedtest.nix
    ./tunnel.nix
  ];

  options.homelab = {
    domain = lib.mkOption {
      type = lib.types.str;
      default = "kakatkarakshay.dev";
    };
    acmeEmail = lib.mkOption {
      type = lib.types.str;
      default = "me@kakatkarakshay.dev";
    };
    interface = lib.mkOption {
      type = lib.types.str;
      description = "Network interface that serves HTTP and HTTPS.";
    };
    address = lib.mkOption {
      type = lib.types.str;
      description = "Address of the host on the management network.";
    };
    listenAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Addresses the web server listens on.";
    };
    tunnelAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [ "127.0.0.1" ];
      description = "Addresses the Cloudflare tunnel connects from.";
    };
    iotInterface = lib.mkOption {
      type = lib.types.str;
      description = "Network interface on the IoT network.";
    };
    secrets = {
      cloudflareApiToken = lib.mkOption {
        type = lib.types.path;
        description = "File holding a Cloudflare token that can edit DNS for the domain.";
      };
      authentikOutpostEnv = lib.mkOption {
        type = lib.types.path;
        description = "Environment file that sets AUTHENTIK_TOKEN.";
      };
      tunnelCredentials = lib.mkOption {
        type = lib.types.path;
        description = "Credentials file of the Cloudflare tunnel, whose routes Terraform manages.";
      };
    };
  };
}
