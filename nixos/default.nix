{ lib, ... }:

{
  imports = [
    ./authentik-outpost.nix
    ./bluebubbles.nix
    ./ingress.nix
    ./jiotv.nix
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
