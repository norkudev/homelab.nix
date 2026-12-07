{
  pkgs,
  ...
}: {
  # Norkudev's NixOS account, shared by every host that creates it. A host
  # lists this aspect (flake.modules.nixos."user.norkudev") in its imports
  # and adds per-host groups with
  # `users.users.norkudev.extraGroups = [ ... ]` (list options merge).
  flake.modules.nixos."user.norkudev" = {
    users.users.norkudev = {
      isNormalUser = true;
      shell = pkgs.zsh;
      description = "norkudev";
    };
  };

  # Home Manager identity for the norkudev user. Each host wires this
  # aspect into home-manager.users.norkudev; it gets `pkgs` from
  # home-manager.useGlobalPkgs = true — the shared instance.
  flake.modules.homeManager.norkudev = {
    home = {
      username = "norkudev";
      homeDirectory = "/home/norkudev";
      stateVersion = "26.05";
    };

    # Enable home-manager programs
    programs.home-manager.enable = true;

    # Git identity: user-specific, kept here so the shared git feature
    # (modules/features/git.nix) doesn't hardcode this user's details.
    programs.git.settings.user = {
      name  = "norkudev";
      email = "norkudev@gmail.com";
    };
  };
}
