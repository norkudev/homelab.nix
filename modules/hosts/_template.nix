# ---------------------------------------------------------------------------
# HOST TEMPLATE — copy this file to modules/hosts/<host>.nix and adapt.
#
# import-tree skips files with a `/_` path segment, so this template is
# NOT part of the module tree: it never evaluates and never gets a
# nixosConfigurations output. Rename the copy to activate it.
#
# To create a new host:
#   1. cp modules/hosts/_template.nix modules/hosts/<host>.nix
#   2. Replace every "<host>" (file name, nixos.hosts, aspect name,
#      networking.hostName) with the real name.
#   3. Keep `base` first in imports, then add the aspects (features, users,
#      variants) this host consumes.
#   4. Fill in the hardware section from a scan
#      (https://github.com/NixOS/nixos-hardware or `nixos-hardware-scan`).
#   5. git add modules/hosts/<host>.nix   # nix only sees staged files
#      nix flake show .                   # verifies the new output exists
#
# Nothing else to wire — modules/flake.nix generates the
# nixosConfigurations.<host> output and the check automatically.
# ---------------------------------------------------------------------------
{
  config,
  inputs,
  lib,
  ...
}: {
  # This host gets a nixosConfigurations.<name> flake output
  # (see modules/flake.nix); each host file adds its own name.
  config.nixos.hosts = [ "<host>" ];

  # Everything specific to this host in one NixOS module: the feature list
  # (plus the shared base aspect), the user accounts, and the hardware scan
  # results. (Under `config` because this module also sets the flake-level
  # option `config.nixos.hosts`; flake-parts does not allow mixing
  # top-level `flake` attributes with top-level `config`/`options`.)
  config.flake.modules.nixos."<host>" = {
    modulesPath,
    ...
  }: {
    # The host's aspect list: the shared base config every host needs
    # (modules/base.nix) plus everything it consumes from
    # modules/features/ and modules/users/. Aspects are entries of the
    # flake-parts module library, addressed by name through
    # inputs.self.modules.
    imports =
      [
        # (modulesPath + "/installer/scan/<hardware>.nix")

        # User accounts: the common settings come from the user file
        # (modules/users/<user>.nix); per-host extraGroups below. Quoted
        # aspect names (like this one and the .base/.gui variants) are
        # referenced via inputs.self.modules, not by bare string.
        inputs.self.modules.nixos."user.norkudev"
      ]
      ++ (with inputs.self.modules.nixos; [
        # Base config every host needs (modules/base.nix)
        base

        # Features this host consumes (see modules/features/):
        # docker
      ])
      # Variant aspects: features split into .base/.gui so each host picks
      # what it needs (see the feature files).
      ++ (with inputs.self.modules; [
        # nixos."bitwarden.base"
      ]);

    # Host identity.
    networking.hostName = "<host>";

    # Per-host groups for each user (the account itself comes from the
    # user aspect, flake.modules.nixos."user.<user>").
    users.users.norkudev.extraGroups = [ "wheel" ];

    # Headless networking — for a host that manages its interfaces
    # itself (NAS with a static address, VM with a bridge). The base
    # values (NetworkManager + DHCP) are mkDefault, so plain
    # assignments here override them.
    # networking.networkmanager.enable = false;
    # networking.useDHCP = false;
    # networking.interfaces.eth0 = {
    #   ipv4.addresses = [{ address = "192.168.1.10"; prefix = 24; }];
    # };
    # networking.nameservers = [ "192.168.1.1" ];

    # Home-manager wiring — only if this host manages user settings:
    # add the `home-manager` aspect to the imports above, then list
    # everything the user gets on this host:
    # home-manager.users.norkudev = {
    #   imports = with inputs.self.modules.homeManager; [
    #     norkudev
    #     git
    #     zsh
    #   ];
    # };

    # ------------------------------------------------------------------
    # Hardware: nixos-hardware scan results for this machine.
    # ------------------------------------------------------------------
    # boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" ];

    # fileSystems."/" =
    #   { device = "/dev/disk/by-uuid/<uuid>";
    #     fsType = "ext4";
    #   };

    # fileSystems."/boot" =
    #   { device = "/dev/disk/by-uuid/<uuid>";
    #     fsType = "vfat";
    #     options = [ "fmask=0077" "dmask=0077" ];
    #   };

    # swapDevices =
    #   [ { device = "/dev/disk/by-uuid/<uuid>"; }
    #   ];
  };
}
