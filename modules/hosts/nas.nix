{
  config,
  inputs,
  lib,
  ...
}: {
  # This host gets a nixosConfigurations.<name> flake output
  # (see modules/flake.nix); each host file adds its own name.
  config.nixos.hosts = [ "nas" ];

  # Everything specific to this host in one NixOS module: the feature list
  # (plus the shared base aspect), the incus storage wiring, the per-host
  # user groups, and the hardware scan results. (Under `config` because this
  # module also sets the flake-level option `config.nixos.hosts`; flake-parts
  # does not allow mixing top-level `flake` attributes with top-level
  # `config`/`options`.)
  config.flake.modules.nixos."nas" = {
    modulesPath,
    ...
  }: {
    # The host's aspect list: the shared base config every host needs
    # (modules/base.nix) plus everything it opts into from
    # modules/features/ and modules/users/. Aspects are entries of the
    # flake-parts module library, so they are addressed by name through
    # inputs.self.modules.
    imports =
      [
        (modulesPath + "/installer/scan/not-detected.nix")
        # User account: common settings (modules/users/norkudev.nix),
        # per-host extraGroups below. Quoted aspect names (like this one
        # and the .base/.gui variants) are referenced via
        # inputs.self.modules, not by bare string.
        inputs.self.modules.nixos."user.norkudev"
      ]
      ++ (with inputs.self.modules.nixos; [
        # Base config every host needs (modules/base.nix)
        base

        # Services
        incus
      ]);

    # Host identity.
    networking.hostName = "nas";
    # ZFS needs a hostId to distinguish pool copies.
    networking.hostId = "bf2f9d4b";

    # Incus (with its managed networking) requires nftables as the
    # firewall backend.
    networking.nftables.enable = true;

    # ------------------------------------------------------------------
    # Incus (HAOS VM + multiple LXCs).
    # ------------------------------------------------------------------
    # The ZFS pool `tank` already exists on the machine. Enable ZFS
    # filesystem support and list the pool so NixOS imports it at boot
    # (the pool is not host-mounted — incus owns it, so it can't be
    # discovered through fileSystems). incusd mounts the pool itself — do
    # NOT also mount /mnt/tank on the host (double mount).
    boot.supportedFilesystems = [ "zfs" ];
    boot.zfs.extraPools = [ "tank" ];
    # No ZFS root pool on this host: keep force-import off (the 26.05
    # stateVersion would default it to `true`).
    boot.zfs.forceImportRoot = false;

    # Declare `tank` as the incus storage pool: the preseed is re-applied
    # by NixOS, so it stays declarative without touching existing
    # instances.
    virtualisation.incus.preseed = {
      storage_pools = [
        {
          name = "tank";
          driver = "zfs";
        }
      ];
    };

    # Per-host groups for the norkudev account (the account itself comes
    # from the user aspect, flake.modules.nixos."user.norkudev"):
    # incus-admin manages the daemon, zfs manages pools, wheel for sudo.
    users.users.norkudev.extraGroups = [ "wheel" "incus-admin" "zfs" ];

    # ------------------------------------------------------------------
    # Hardware: nixos-hardware scan results for this machine.
    # TODO(nas): replace the placeholder UUIDs (and the kernel module
    # lists) with values from a scan run on the machine. The OS lives on
    # a separate ext4 disk; the ZFS pool `tank` is intentionally NOT
    # mounted here (incus owns it).
    # ------------------------------------------------------------------
    # boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usb_storage" ];

    # Needed for the HAOS VM (pick the one that matches the CPU):
    # boot.kernelModules = [ "kvm-intel" ];

    # The root filesystem assertion requires the entry to exist; the
    # UUID placeholders below must be filled in before deploying.
    fileSystems."/" =
      { device = "/dev/disk/by-uuid/<TODO-root-uuid>";
        fsType = "ext4";
      };

    fileSystems."/boot" =
      { device = "/dev/disk/by-uuid/<TODO-boot-uuid>";
        fsType = "vfat";
        options = [ "fmask=0077" "dmask=0077" ];
      };
  };
}
