{
  ...
}: {
  # Gaming: Steam/Proton (works on Wayland via XWayland; Gamescope bundles
  # its own X server) + the game engine
  flake.modules.nixos.gaming = { pkgs, ... }: {
    # Steam + Proton. The module also installs steam-devices-udev-rules and
    # enables hardware.steam-hardware (controller support).
    programs.steam.enable = true;

    # Game engine
    environment.systemPackages = [ pkgs.godot ];
  };
}
