{
  inputs,
  ...
}: {
  # home-manager system-side wiring, shared by all hosts that manage user
  # settings. Per-host wiring (home-manager.users.<user> = { imports = ... })
  # is done in the host that consumes this aspect.
  flake.modules.nixos."home-manager" = {
    imports = [ inputs.home-manager.nixosModules.home-manager ];

    home-manager = {
      useGlobalPkgs = true;
      useUserPackages = true;
      backupCommand = "cp \"$1\" \"$1.$(date +%Y%m%d-%H%M%S)\"";
    };
  };
}
