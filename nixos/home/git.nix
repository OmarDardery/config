{
  pkgs,
  lib,
  profile,
  ...
}:
{
  home.packages = [ pkgs.delta ];
  programs.git = {
    enable = true;
    lfs.enable = true;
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
      core.pager = "delta";
      interactive.diffFilter = "delta --color-only";
      delta = {
        navigate = true;
        line-numbers = true;
      };
      merge.conflictStyle = "zdiff3";
    };
  };
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = false;
    settings = {
      git_protocol = "ssh";
      prompt = "enabled";
    };
  };
}
