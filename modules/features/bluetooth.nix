{
  ...
}: {
  # Bluetooth, split into variants so each host picks what it needs: any
  # host with a controller lists .base, a desktop lists both.
  flake.modules.nixos."bluetooth.base" = {
    # bluez stack + controller power-on (safe on headless hosts)
    hardware.bluetooth.enable = true;
    hardware.bluetooth.powerOnBoot = true;
  };

  flake.modules.nixos."bluetooth.gui" = {
    # blueman GUI manager (graphical hosts only)
    services.blueman.enable = true;
  };
}
