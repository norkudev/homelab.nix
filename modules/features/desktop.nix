{
  ...
}: {
  # Desktop plumbing shared by graphical hosts: XDG portals, AppImage
  # support, 32-bit graphics
  flake.modules.nixos.desktop = { pkgs, ... }: {
    xdg.portal = {
      enable = true;

      # xdg-desktop-portal-hyprland is added automatically by the
      # programs.hyprland module; only the gtk portal needs listing.
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
    };

    programs.appimage = {
      enable = true;
      binfmt = true;
    };

    hardware.graphics = {
      enable = true;
      enable32Bit = true;
    };
  };
}
