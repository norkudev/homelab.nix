{
  ...
}: {
  # GUI apps: office suite and productivity apps
  flake.modules.nixos.apps = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      # Office
      libreoffice

      # Apps
      discord
      obsidian
    ];

    xdg.mime.defaultApplications = {
      "application/msword" = "libreoffice-writer.desktop";
      "application/vnd.openxmlformats-officedocument.wordprocessingml.document" = "libreoffice-writer.desktop";
    };
  };
}
