{
  config,
  inputs,
  lib,
  ...
}:
let
  # Single shared package set for all top-level modules. Importing nixpkgs
  # directly (instead of legacyPackages) lets us set allowUnfree once, so
  # unfree packages (discord, steam, ...) evaluate everywhere.
  pkgs = import inputs.nixpkgs {
    system = config.system.default;
    config.allowUnfree = true;
  };
in
{
  options.system.default = lib.mkOption {
    type = lib.types.str;
    default = "x86_64-linux";
    description = "The default system used across configurations";
  };

  # Each host file (modules/hosts/<host>.nix) adds its name here and defines
  # its NixOS module as flake.modules.nixos.<host>; modules/flake.nix
  # generates one nixosConfigurations output per entry.
  options.nixos.hosts = lib.mkOption {
    type = lib.types.listOf lib.types.str;
    default = [ ];
    description = "Host names that get a nixosConfigurations output (see modules/flake.nix)";
  };

  # Expose `pkgs` as a module argument so top-level modules can destructure
  # `{ pkgs, ... }` directly. flake-parts' specialArgs do not include it.
  config._module.args.pkgs = pkgs;
}
