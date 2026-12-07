{
  ...
}: {
  # Browsers: system packages (NixOS side)
  flake.modules.nixos.browsers = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      brave
    ];
  };

  # Browsers: per-user settings (home-manager side)
  flake.modules.homeManager.browsers = {
    # Force-dark all web content: the declarative equivalent of enabling
    # the #webcontents-force-dark flag in brave://flags — Chromium reads
    # enable-features from Local State at startup. The browser UI itself
    # follows the system color scheme (set by Noctalia's gtk3/gtk4
    # templates). Delete this section to go back to per-site dark mode.
    xdg.configFile."brave/User Data/Local State".text = ''
      {
        "browser": {},
        "profile": {},
        "preferences": {
          "enable-features": "WebContentsForceDark"
        }
      }
    '';
  };
}
