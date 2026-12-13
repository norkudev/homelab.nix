{
  config,
  inputs,
  lib,
  ...
}:
{
  # This host gets a nixosConfigurations.<name> flake output
  # (see modules/flake.nix); each host file adds its own name.
  config.nixos.hosts = [ "home-desktop" ];

  # Everything specific to this host in one NixOS module: the feature list
  # (plus the shared base aspect), the home-manager wiring, the per-host
  # user groups, and the hardware scan results. (Under `config` because this
  # module also sets the flake-level option `config.nixos.hosts`; flake-parts
  # does not allow mixing top-level `flake` attributes with top-level
  # `config`/`options`.)
  config.flake.modules.nixos."home-desktop" = {
    config,
    modulesPath,
    ...
  }: {
    # The host's aspect list: the shared base config every host needs
    # (modules/base.nix) plus everything it opts into from
    # modules/features/. Aspects are entries of the flake-parts module
    # library, so they are addressed by name through inputs.self.modules.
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

        # Display: compositor, shell + greeter, desktop plumbing, sound
        hyprland
        noctalia
        desktop
        sound

        # Services
        docker

        # Apps
        browsers
        apps
        gaming
        local-llm

        # Tools
        dev
        # Neovim + Nerd Font (terminal-centric host)
        nvim

        # home-manager
        home-manager
      ])
      # Variant aspects: features split into .base/.gui so each host picks
      # what it needs (see the feature files). Both variants are listed
      # here; headless hosts would list only the .base ones.
      ++ (with inputs.self.modules; [
        # Bluetooth: stack + GUI manager
        nixos."bluetooth.base"
        nixos."bluetooth.gui"
        # Bitwarden: CLI + desktop client
        nixos."bitwarden.base"
        nixos."bitwarden.gui"
        # QMK keyboard flashing: CLI + GUI
        nixos."qmk.base"
        nixos."qmk.gui"
      ]);

    # Host identity.
    networking.hostName = "home-desktop";

    # Which user sits at this machine: default user for the Noctalia
    # greeter (the feature, modules/features/noctalia.nix, ships no
    # default of its own).
    services.displayManager.noctalia-greeter.settings.user.default = "norkudev";

    # home-manager: everything norkudev gets on this host — the user
    # identity module (modules/users/norkudev.nix) plus the user-side
    # features from modules/features/.
    home-manager.users.norkudev = {
      imports =
        (with inputs.self.modules.homeManager; [
          norkudev
          git
          zsh
          kitty
          ghostty
          browsers
          noctalia
        ])
        # Quoted home-manager aspect names (the zed variants) are referenced
        # by explicit access, not by bare string (like on the NixOS side).
        ++ [
          inputs.self.modules.homeManager."zed.base"
          inputs.self.modules.homeManager."zed.llm"
        ];
    };

    # Per-host groups for the norkudev account (the account itself comes
    # from the user aspect, flake.modules.nixos."user.norkudev").
    users.users.norkudev.extraGroups = [ "networkmanager" "wheel" "video" "input" "docker" ];

    # ------------------------------------------------------------------
    # Hardware: nixos-hardware scan results for this machine.
    # ------------------------------------------------------------------
    boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "ahci" "usbhid" "usb_storage" "sd_mod" ];
    boot.kernelModules = [ "kvm-amd" ];

    # Wi-Fi 7 (802.11be): install the regulatory database and set the LV
    # domain so the 6 GHz band (5945–6425 MHz) is legal to use here.
    hardware.wirelessRegulatoryDatabase = true;
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom="LV"
    '';

    # Non-redistributable firmware (linux-firmware-nonfree) on top of the
    # redistributable set: some Wi-Fi 7 NICs (Qualcomm WCN785x / QCN9274,
    # Broadcom) only ship their firmware there. Drop this if the card is
    # MediaTek (MT7925) or Intel (BE200) — linux-firmware covers those.
    hardware.enableAllFirmware = true;

    fileSystems."/" =
      { device = "/dev/disk/by-uuid/d13e652d-0fc6-4dfd-a62d-f8a98b0a27de";
        fsType = "ext4";
      };

    fileSystems."/boot" =
      { device = "/dev/disk/by-uuid/41B8-87BD";
        fsType = "vfat";
        options = [ "fmask=0077" "dmask=0077" ];
      };

    swapDevices =
      [ { device = "/dev/disk/by-uuid/25469d81-0886-4eff-9171-d6636c037022"; }
      ];

    hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
  };
}
