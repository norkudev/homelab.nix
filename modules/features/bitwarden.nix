{
  ...
}: {
  # Bitwarden, split into variants so each host picks what it needs: a
  # headless host lists only .base, a desktop lists both.
  flake.modules.nixos."bitwarden.base" = { pkgs, ... }: {
    # CLI client (safe on headless hosts)
    environment.systemPackages = [ pkgs.bitwarden-cli ];
  };

  flake.modules.nixos."bitwarden.gui" = { pkgs, ... }: {
    # desktop (GUI) client (graphical hosts only)
    environment.systemPackages = [ pkgs.bitwarden-desktop ];
  };
}
