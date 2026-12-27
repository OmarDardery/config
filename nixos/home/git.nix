{
  lib,
  profile,
  ...
}:
{
  programs.git = {
    enable = true;
    ignores = [
      ".DS_Store"
      "*~"
      "*.swp"
      ".direnv/"
    ];
    settings = {
      init.defaultBranch = "main";
      push.autoSetupRemote = true;
      pull.rebase = true;
      rebase = {
        autoStash = true;
        autoSquash = true;
      };
      fetch.prune = true;
      rerere = {
        enabled = true;
        autoupdate = true;
      };
      diff = {
        algorithm = "histogram";
        colorMoved = "default";
      };
      commit.verbose = true;
      branch.sort = "-committerdate";
      user = lib.mkIf (profile.gitName != null || profile.gitEmail != null) {
        name = lib.mkIf (profile.gitName != null) profile.gitName;
        email = lib.mkIf (profile.gitEmail != null) profile.gitEmail;
      };
      merge.conflictStyle = "zdiff3";
    };
  };
}
