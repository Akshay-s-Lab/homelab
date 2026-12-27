{
  description = "Home services as NixOS modules";

  outputs = _: {
    nixosModules = {
      default = ./nixos;
      alerts = ./nixos/alerts.nix;
    };
  };
}
