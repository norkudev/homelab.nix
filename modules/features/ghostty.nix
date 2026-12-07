{
  ...
}: {
  # Ghostty: terminal config
  flake.modules.homeManager.ghostty = {
    programs.ghostty = {
      enable = true;

      settings = {
        font-size = 14;
        window-padding-x = 10;
        window-padding-y = 10;
      };
    };
  };
}
