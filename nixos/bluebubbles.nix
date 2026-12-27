{
  homelab.sites.bluebubbles = {
    upstream = "http://192.168.20.3:1234";
    requireLogin = true;
    publicPaths = [
      "/api"
      "/socket.io"
    ];
  };
}
