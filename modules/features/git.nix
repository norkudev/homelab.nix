{
  ...
}: {
  # Git: program config (libsecret credential helper). User identity
  # (name/email) is user-specific, not feature-specific — it lives in the
  # user module (modules/users/<user>.nix) so that another user listing
  # this aspect doesn't inherit someone else's identity.
  flake.modules.homeManager.git = { pkgs, ... }: {
    programs.git = {
      enable = true;
      # home-manager's git module has no libsecret option, so override the
      # package to build git with libsecret and point the credential helper
      # at its binary.
      settings = {
        credential.helper = "${
          pkgs.git.override { withLibsecret = true; }
        }/bin/git-credential-libsecret";
      };
    };
  };
}
