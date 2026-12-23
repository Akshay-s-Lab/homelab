{ config, lib, ... }:

let
  dataDir = "/var/lib/node-red";
  uid = "1000";
in
{
  options.homelab.nodeRed.enable = lib.mkEnableOption "Node-RED";

  config = lib.mkIf config.homelab.nodeRed.enable {
    systemd.tmpfiles.rules = [ "d ${dataDir} 0700 ${uid} ${uid} -" ];

    virtualisation.oci-containers.containers.node-red = {
      image = "docker.io/nodered/node-red:5.0.12@sha256:00fffe22270e5d7428240f1ba249dcb5ef7559e2744ffe0878d6d5eb94d032c8";
      volumes = [ "${dataDir}:/data" ];
      ports = [ "127.0.0.1:1880:1880" ];
      extraOptions = [
        "--cap-drop=ALL"
        "--security-opt=no-new-privileges"
      ];
    };

    homelab = {
      sites.node-red = {
        upstream = "http://127.0.0.1:1880";
        requireLogin = true;
      };
      backup.paths = [ dataDir ];
    };
  };
}
