{
  config,
  inputs,
  ...
}:
let
  lib = inputs.nixpkgs.lib;
  forHost = name: lib.nixosSystem {
    system = config.system.default;
    modules = [ inputs.self.modules.nixos."${name}" ];
  };
in
{
  # Declares the flake.modules option — the module library that features
  # publish their aspects into (flake.modules.<class>.<aspect>) and hosts
  # consume through inputs.self.modules. Adds class type checking, so a
  # home-manager module imported into a NixOS config is a simple error.
  imports = [ inputs.flake-parts.flakeModules.modules ];

  # One nixosConfiguration per entry in config.nixos.hosts. Each host file
  # (modules/hosts/<host>.nix) adds its own name there and defines its NixOS
  # module as flake.modules.nixos.<host>; that is the only wiring a new host
  # needs, so this file never changes.
  flake.nixosConfigurations = lib.genAttrs config.nixos.hosts forHost;

  # Full system build per host so `nix flake check .` (or CI) fails on a
  # broken configuration. Nested under the system so `nix flake check` does
  # not warn about "incompatible systems".
  flake.checks.${config.system.default} = lib.genAttrs config.nixos.hosts (name:
    (forHost name).config.system.build.toplevel);
}
