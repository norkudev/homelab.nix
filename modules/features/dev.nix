{
  ...
}: {
  # Development environment: common CLI tooling
  flake.modules.nixos.dev = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      python3
      nodejs
      opencode
      godot
    ];

    # Per-directory environments (hooks into all shells via /etc/direnv)
    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
  };
}
