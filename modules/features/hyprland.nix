{
  ...
}: {
  # Hyprland desktop: UWSM session and related apps (bar/launcher/
  # notifications are provided by Noctalia)
  flake.modules.nixos.hyprland = { pkgs, ... }: {
    environment.etc = {
      "xdg/wallpapers/default.jpg" = {
        source = ../../dotfiles/hyprland/wallpapers/wallpaper.jpg;
      };
      # System-wide XDG configuration
      "xdg/hypr/hyprland.lua" = {
        source = ../../dotfiles/hyprland/config/hyprland.lua;
      };
    };

    environment.sessionVariables.NIXOS_OZONE_WL = "1"; # This variable fixes electron apps in wayland

    programs.thunar.enable = true;
    programs.xfconf.enable = true;

    programs.hyprland = {
      enable = true;
      xwayland.enable = true;
      withUWSM = true;
    };

    # Not listed here (already provided by enabled modules):
    # - hyprland: programs.hyprland module
    # - xdg-desktop-portal-hyprland: programs.hyprland module + xdg.portal.extraPortals
    # - gnome-keyring: services.gnome.gnome-keyring
    # - screenshot tooling: Noctalia's built-in capture stack
    #   (output policy in [shell.screenshot], dotfiles/noctalia/config.toml)
    environment.systemPackages = with pkgs; [
      yad
      pavucontrol
      pamixer
      seahorse

      hyprpolkitagent

      imv # pictures
      vlc # videos
    ];

    services = {
      dbus.enable = true;
      gnome.gnome-keyring.enable = true;
      gvfs.enable = true; # Mount, trash, and other functionalities
      tumbler.enable = true; # Thumbnail support for images
    };
  };
}
