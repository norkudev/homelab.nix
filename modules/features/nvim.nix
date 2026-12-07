{
  ...
}: {
  # Neovim: system-wide install and shared (XDG) config
  flake.modules.nixos.nvim = { pkgs, ... }: {
    environment.systemPackages = with pkgs; [
      neovim
    ];

    # System-wide nvim config, installed to /etc/xdg/config/nvim (XDG
    # fallback). A user can still override it with their own
    # ~/.config/nvim.
    environment.etc = {
      "xdg/config/nvim/init.lua" = {
        source = ../../dotfiles/nvim/init.lua;
      };
      "xdg/config/nvim/lua" = {
        source = ../../dotfiles/nvim/lua;
      };
      "xdg/config/nvim/after" = {
        source = ../../dotfiles/nvim/after;
      };
      "xdg/config/nvim/ftplugin" = {
        source = ../../dotfiles/nvim/ftplugin;
      };
    };
  };
}
