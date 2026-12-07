{
  ...
}: {
  # Sound: PipeWire (+ ALSA, 32-bit, Pulse compat) with RTKit
  flake.modules.nixos.sound = {
    security.rtkit.enable = true;
    services.pipewire = {
      enable = true;
      alsa.enable = true;
      alsa.support32Bit = true;
      pulse.enable = true;
    };
  };
}
