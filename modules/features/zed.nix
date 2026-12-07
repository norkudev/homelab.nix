{
  ...
}: {
  # Zed, split into variants so each user picks what they need: a host
  # without a local LLM lists only .base.
  #
  # .base: editor config + extensions, and nixd (Nix LSP) on PATH.
  flake.modules.homeManager."zed.base" = { pkgs, ... }: {
    # nixd: LSP for .nix files, looked up on PATH by Zed's "nix" extension.
    # (home-manager has no programs.nixd module, so add the package directly.)
    home.packages = [ pkgs.nixd ];

    programs.zed-editor = {
      enable = true;

      # Auto-installed from the Zed extension registry on startup
      extensions = [
        "nix"
        "toml"
        "dracula"
      ];

      userSettings = {
        theme = {
          mode = "dark";
          light = "One Light";
          dark = "Dracula";
        };

        files = {
          autosave = {
            after_delay = {
              milliseconds = 1000;
            };
          };
        };

        # The "nix" extension registers TWO servers for Nix: `nil` (oxalica/nil,
        # must be installed manually) and `nixd` (found on PATH). Disable nil and
        # use nixd. Entries must be strings: "name", "!name" (disable), "..." (rest).
        languages = {
          Nix = {
            language_servers = [ "nixd" "!nil" ];
          };
        };
      };
    };
  };

  # .llm: local LLM + agent wiring. Requires the `local-llm` feature
  # (llama-server on :9931) and `opencode` on PATH (the `dev` feature) —
  # list this variant only on users/hosts that have both.
  flake.modules.homeManager."zed.llm" = {
    programs.zed-editor.userSettings = {
      # Local LLM: llama-server (see `llm` shell function, default port 9931).
      # Models are discovered automatically from the running server, so no
      # model list is needed - whichever .gguf you loaded with `llm` will
      # show up in the model dropdown.
      language_models = {
        "llama.cpp" = {
          api_url = "http://localhost:9931";
        };
      };

      agent_servers = {
        "OpenCode2" = {
          "type" = "custom";
          "command" = "opencode";
          "args" = ["acp"];
        };
      };
    };
  };
}
