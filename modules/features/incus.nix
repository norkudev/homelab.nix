{
  ...
}: {
  # Incus: daemon (incusd) + client for containers and VMs.
  #
  # The NixOS module adds the `incus` client to PATH on its own. Storage
  # pools are machine-specific, so each host declares its pool(s) in
  # `virtualisation.incus.preseed` (e.g. a ZFS pool) — see
  # modules/hosts/nas.nix.
  flake.modules.nixos.incus = {
    virtualisation.incus.enable = true;
  };
}
