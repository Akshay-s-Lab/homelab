{
  description = "Home services as NixOS modules";

  outputs = _: {
    nixosModules.default = ./nixos;
  };
}
