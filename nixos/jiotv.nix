let
  dataDir = "/var/lib/jiotv";
  uid = "1000";
in
{
  systemd.tmpfiles.rules = [ "d ${dataDir} 0700 ${uid} ${uid} -" ];

  virtualisation.oci-containers.containers.jiotv = {
    image = "ghcr.io/jiotv-go/jiotv_go:latest@sha256:af24cc3c5adfa02aa5e91110c5ff620c3d9fd1e37500c078430a6419e3f4e4cb";
    cmd = [
      "serve"
      "--public"
      "--port"
      "5001"
    ];
    user = "${uid}:${uid}";
    environment = {
      TZ = "Asia/Kolkata";
      JIOTV_PATH_PREFIX = "/data";
      JIOTV_DRM = "true";
      JIOTV_EPG = "true";
    };
    volumes = [ "${dataDir}:/data" ];
    ports = [ "127.0.0.1:5001:5001" ];
    extraOptions = [
      "--cap-drop=ALL"
      "--security-opt=no-new-privileges"
    ];
  };

  homelab.sites.tv = {
    upstream = "http://127.0.0.1:5001";
    extraConfig = ''
      allow 192.168.0.0/16;
      deny all;
    '';
  };
}
