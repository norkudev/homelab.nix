{
  ...
}: {
  # Docker daemon
  flake.modules.nixos.docker = {
    virtualisation.docker.enable = true;
  };
}
