{
  pkgs,
  ...
}: {
  # Base config every host needs: the nix/nixpkgs wiring, base packages,
  # fonts, boot, networking, locale, maintenance, and the default shell.
  # This is shared infrastructure, not an opt-in feature — but it is
  # consumed like any other aspect: every host file lists `base` in its
  # imports. Values a host may legitimately want to change are `mkDefault`,
  # so a plain assignment in the host file overrides them (e.g. a headless
  # NAS: other kernel, different time zone, a minimal package set).
  #
  # The flake-level `pkgs` is captured *lexically* by the NixOS module
  # below, like in the host files: it must not destructure the NixOS
  # `pkgs` module argument, because setting `nixpkgs.pkgs = pkgs` from it
  # would be circular — NixOS resolves that argument through
  # `_module.args`, which is derived from the `nixpkgs.pkgs` option.
  flake.modules.nixos."base" = {
    config,
    lib,
    ...
  }: {
    # Resolve the same shared (allowUnfree) package set in `nix-shell -p`,
    # `nix-env`, etc. instead of a fresh default instance.
    nix = {
      nixPath = [ "nixpkgs=${pkgs.path}" ];
      settings = {
        experimental-features = [ "nix-command" "flakes" ];
      };
    };

    # Use the shared top-level pkgs (which already has allowUnfree = true)
    # so the NixOS system and the flake's modules share one instantiation.
    # Note: nixpkgs.config must stay untouched — NixOS asserts it is empty
    # when nixpkgs.pkgs is an externally created instance.
    nixpkgs.pkgs = pkgs;

    # Basic system programs. A host that wants a different set overrides
    # this wholesale (the base value is mkDefault); hosts that want to add
    # packages just set their own list — list options merge.
    environment.systemPackages = lib.mkDefault (with pkgs; [
      # Utils
      curl
      wget
      git

      # Monitoring / system info
      btop
      fastfetch

      # Transfer files from phone
      # (mtpfs was removed from nixpkgs: unmaintained, depends on fuse2)
      android-tools

      # Boot manager
      efibootmgr

      # Networking
      iw
    ]);

    # JetBrainsMono Nerd Font: kitty maps it (features/kitty.nix) and
    # terminal apps (nvim, zsh, ...) rely on its symbols for icons. The
    # old `nerdfonts` package set was removed from nixpkgs and replaced by
    # `nerd-fonts` (cask names in the attrset, e.g.
    # `nerd-fonts.jetbrains-mono`).
    # Plain (not mkDefault): nixpkgs' font module defines its own default
    # set for graphical desktops (fonts.enableDefaultPackages, enabled by
    # the graphical-desktop module); same-priority list definitions are
    # concatenated, so this adds the Nerd Font to that set. mkDefault would
    # lose to it and the font would silently vanish.
    fonts.packages = [ pkgs."nerd-fonts"."jetbrains-mono" ];

    # Bootloader: systemd-boot (all hosts are modern EFI machines).
    boot.loader.systemd-boot.enable = true;

    # Newest kernel by default; a host can pin a different kernel series.
    boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_latest;

    # System state version.
    system.stateVersion = lib.mkDefault "26.05";

    # Enable networking. Headless hosts that manage their interfaces
    # themselves (static addresses, systemd-networkd, a VM bridge) override
    # this with a plain assignment; the wifi knob only applies while
    # NetworkManager is on.
    networking.networkmanager.enable = lib.mkDefault true;
    networking.networkmanager.wifi.powersave =
      lib.mkIf config.networking.networkmanager.enable false;

    # Enables DHCP on each ethernet and wireless interface.
    networking.useDHCP = lib.mkDefault true;

    # Set your time zone.
    time.timeZone = lib.mkDefault "Europe/Riga";

    # Select internationalisation properties.
    i18n.defaultLocale = "en_US.UTF-8";

    # Clean the Nix store daily, keeping the last 5 generations.
    programs.nh.clean = {
      enable = true;
      dates = "daily";
      extraArgs = "--keep 5";
    };

    # Default shell.
    programs.zsh.enable = true;
    users.defaultUserShell = pkgs.zsh;

    # The shared pkgs instance is built for this system (see
    # system.default in modules/nixpkgs.nix); a host on another
    # architecture overrides this.
    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  };
}
