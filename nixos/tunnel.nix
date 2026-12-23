{ config, ... }:

{
  services.cloudflared = {
    enable = true;
    tunnels."8d14e9c6-dd2e-4917-9969-816a667ae647" = {
      credentialsFile = config.homelab.secrets.tunnelCredentials;
      default = "http_status:404";
    };
  };
}
