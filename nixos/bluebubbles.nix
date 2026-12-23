{
  homelab.sites.bluebubbles = {
    upstream = "http://192.168.1.13:1234";
    requireLogin = true;
    publicPaths = [
      "/api"
      "/socket.io"
    ];
  };
}
