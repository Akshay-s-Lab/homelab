{ lib, ... }:

{
  imports = [
    ./authentik-outpost.nix
    ./backup.nix
    ./bluebubbles.nix
    ./home-assistant.nix
    ./ingress.nix
    ./mosquitto.nix
    ./node-red.nix
    ./openspeedtest.nix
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
    listenAddresses = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      description = "Addresses the web server listens on.";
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
    };
  };
}
