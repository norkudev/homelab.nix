{
  ...
}: {
  # Noctalia: Wayland desktop shell (bar, dock, launcher, control center,
  # notifications) + its greetd greeter
  flake.modules.nixos.noctalia = { pkgs, ... }: {
    # Display manager: greetd running the Noctalia greeter, whose login
    # screen looks like the Noctalia shell in the session (SDDM's Weston
    # greeter couldn't resolve a cursor theme, so it had no pointer).
    # greetd + Polkit + AccountsService are enabled by the module itself.
    services.displayManager.noctalia-greeter = {
      enable = true;

      settings = {
        # Desktop-entry Name= of the UWSM session
        # (wayland-sessions/hyprland-uwsm.desktop). Hosts running a
        # different session override this.
        session.default = "Hyprland (uwsm-managed)";
        cursor.size = 24;
      };

      # Cursor theme for the greeter's compositor, so the pointer is
      # visible on the login screen.
      cursorTheme = {
        package = pkgs.adwaita-icon-theme;
        name = "Adwaita";
      };
    };

    # The noctalia-greeter module reads this to own /var/lib/noctalia-greeter;
    # it has no NixOS-side default.
    services.greetd.settings.default_session.user = "greeter";

    programs.noctalia = {
      enable = true;

      # Run Noctalia as a systemd user service instead of launching it from
      # the compositor config. It starts after the compositor is ready and
      # before XDG autostart apps, so systray registration doesn't race.
      #
      # The UWSM-managed Hyprland session (hyprland-uwsm.desktop, provided by
      # programs.hyprland.withUWSM) activates
      # `wayland-session@hyprland.desktop.target` — the instance name is the
      # desktop entry ID from the session's Exec= line (lowercase, with the
      # .desktop suffix) and systemd unit names are case-sensitive. Hosts
      # using a different compositor/session should override
      # programs.noctalia.systemd.target.
      systemd = {
        enable = true;
        target = "wayland-session@hyprland.desktop.target";
      };

      # NetworkManager, Bluetooth, UPower, power-profiles-daemon — the
      # services behind Noctalia's wifi, battery, bluetooth and brightness
      # features. All use mkDefault, so host-level settings still win.
      recommendedServices.enable = true;
    };

    # Backing for the gtk3/gtk4 theme templates (see
    # dotfiles/noctalia/config.toml): their post-hook syncs
    # org.gnome.desktop.interface.color-scheme through dconf — the
    # "system is dark" signal Chromium apps (Brave) read to switch their
    # UI and web content to dark mode. gsettings-desktop-schemas provides
    # the schema so the key is readable; dconf provides the backend and
    # libdconf (dlopened by the apps that read it).
    environment.systemPackages = with pkgs; [
      dconf
      gsettings-desktop-schemas
    ];
  };

  # The shell itself comes from the shared nixpkgs via programs.noctalia
  # (package + user service). The declarative shell config lives in this
  # home-manager side: the 5.5.0 package does not read system defaults from
  # /etc/xdg/noctalia/ (added upstream in v5.6.0), so only
  # ~/.config/noctalia/ has any effect.
  flake.modules.homeManager.noctalia = {
    # Precedence: built-in defaults < this file < the GUI-managed
    # ~/.local/state/noctalia/settings.toml (loaded last, wins).
    home.file.".config/noctalia/config.toml".source =
      ../../dotfiles/noctalia/config.toml;
  };
}
