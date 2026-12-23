{ config, lib, ... }:

let
  cfg = config.homelab;
  outpost = "http://127.0.0.1:9000";

  proxy = upstream: extraConfig: {
    proxyPass = upstream;
    proxyWebsockets = true;
    inherit extraConfig;
  };

  forwardAuth = ''
    auth_request /outpost.goauthentik.io/auth/nginx;
    error_page 401 = @goauthentik_proxy_signin;
    auth_request_set $auth_cookie $upstream_http_set_cookie;
    add_header Set-Cookie $auth_cookie;
    auth_request_set $authentik_username $upstream_http_x_authentik_username;
    proxy_set_header X-authentik-username $authentik_username;
  '';

  authLocations = {
    "/outpost.goauthentik.io".extraConfig = ''
      proxy_pass ${outpost}/outpost.goauthentik.io;
      proxy_set_header Host $host;
      proxy_set_header X-Original-URL $scheme://$http_host$request_uri;
      add_header Set-Cookie $auth_cookie;
      auth_request_set $auth_cookie $upstream_http_set_cookie;
      proxy_pass_request_body off;
      proxy_set_header Content-Length "";
    '';
    "@goauthentik_proxy_signin".extraConfig = ''
      internal;
      add_header Set-Cookie $auth_cookie;
      return 302 /outpost.goauthentik.io/start?rd=$scheme://$http_host$request_uri;
    '';
  };

  virtualHost = site: {
    forceSSL = true;
    useACMEHost = cfg.domain;
    inherit (site) extraConfig;
    locations = {
      "/" = proxy site.upstream (lib.optionalString site.requireLogin forwardAuth);
    }
    // lib.genAttrs site.publicPaths (_: proxy site.upstream "")
    // lib.optionalAttrs site.requireLogin authLocations;
  };
in
{
  options.homelab.sites = lib.mkOption {
    default = { };
    description = "Subdomains served over HTTPS.";
    type = lib.types.attrsOf (
      lib.types.submodule {
        options = {
          upstream = lib.mkOption { type = lib.types.str; };
          requireLogin = lib.mkOption {
            type = lib.types.bool;
            default = false;
          };
          publicPaths = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [ ];
            description = "Paths that skip the Authentik login.";
          };
          extraConfig = lib.mkOption {
            type = lib.types.lines;
            default = "";
          };
        };
      }
    );
  };

  config = {
    security.acme = {
      acceptTerms = true;
      defaults.email = cfg.acmeEmail;
      certs.${cfg.domain} = {
        domain = "*.${cfg.domain}";
        dnsProvider = "cloudflare";
        credentialFiles.CLOUDFLARE_DNS_API_TOKEN_FILE = cfg.secrets.cloudflareApiToken;
        inherit (config.services.nginx) group;
      };
    };

    services.nginx = {
      enable = true;
      defaultListenAddresses = cfg.listenAddresses;
      recommendedProxySettings = true;
      recommendedTlsSettings = true;
      commonHttpConfig = ''
        ${lib.concatMapStrings (address: "set_real_ip_from ${address};\n") cfg.tunnelAddresses}
        real_ip_header CF-Connecting-IP;
      '';
      virtualHosts = {
        _ = {
          default = true;
          rejectSSL = true;
          locations."/".return = "404";
        };
      }
      // lib.mapAttrs' (
        subdomain: site: lib.nameValuePair "${subdomain}.${cfg.domain}" (virtualHost site)
      ) cfg.sites;
    };

    networking.firewall.interfaces.${cfg.interface}.allowedTCPPorts = [
      80
      443
    ];
  };
}
