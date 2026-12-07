{
  ...
}: {
  # QMK keyboard flashing, split into variants so each host picks what it
  # needs: any host with QMK keyboards lists .base, a desktop lists both.
  flake.modules.nixos."qmk.base" = { pkgs, ... }: {
    # CLI flashing tool + udev rules (safe on headless hosts)
    environment.systemPackages = [ pkgs.qmk ];

    # udev rules so QMK keyboards are recognized when plugged in
    services.udev.packages = [
      pkgs.qmk-udev-rules
      pkgs.qmk_hid
    ];
  };

  flake.modules.nixos."qmk.gui" = { pkgs, ... }: {
    # vial GUI flasher (graphical hosts only)
    environment.systemPackages = [ pkgs.vial ];
  };
}
