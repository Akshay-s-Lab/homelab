{
  virtualisation.oci-containers.containers.openspeedtest = {
    image = "docker.io/openspeedtest/latest:v2.0.9@sha256:ba63bc8396e5ea334b58b96d925cd173957649935abb88efc9d8ada112cc45f8";
    user = "101:101";
    environment.DOMAIN_NAME = "";
    volumes = [ "${./openspeedtest.conf}:/etc/nginx/conf.d/OpenSpeedTest-Server.conf:ro" ];
    ports = [ "127.0.0.1:3000:3000" ];
    extraOptions = [
      "--cap-drop=ALL"
      "--security-opt=no-new-privileges"
    ];
  };

  homelab.sites.speedtest = {
    upstream = "http://127.0.0.1:3000";
    extraConfig = ''
      client_max_body_size 35m;
      proxy_buffering off;
      proxy_request_buffering off;
    '';
  };
}
