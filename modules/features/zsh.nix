{
  ...
}: {
  # Zsh: user config (oh-my-zsh, autosuggestions, highlighting, aliases)
  # The NixOS side (programs.zsh.enable, defaultUserShell) lives in the
  # shared base aspect (modules/base.nix).
  flake.modules.homeManager.zsh = {
    programs.zsh = {
      enable = true;
      enableCompletion = true;
      autosuggestion.enable = true;
      syntaxHighlighting.enable = true;
      shellAliases = {
        ".." = "cd ..";
        "..." = "cd ../..";
      };

      oh-my-zsh = {
        enable = true;
        plugins = [ "git" ];
        theme = "robbyrussell";
      };
    };
  };
}
