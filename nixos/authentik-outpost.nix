{ config, ... }:

{
  virtualisation.oci-containers.containers.authentik-outpost = {
    image = "ghcr.io/goauthentik/proxy:2026.11.1@sha256:a6a7097b461c4ce4823363e0bd246352a1278edda66bf905d8aaf91e946bc90b";
    environment = {
      AUTHENTIK_HOST = "https://auth.${config.homelab.domain}";
      AUTHENTIK_INSECURE = "false";
    };
    environmentFiles = [ config.homelab.secrets.authentikOutpostEnv ];
    ports = [ "127.0.0.1:9000:9000" ];
    extraOptions = [
      "--cap-drop=ALL"
      "--read-only"
      "--security-opt=no-new-privileges"
    ];
  };
}
