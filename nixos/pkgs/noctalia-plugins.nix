# Noctalia plugins, pinned by commit: updates never change plugin code. To move
# one forward, read its new code, then change rev and set hash to "".
{ pkgs }:
let
  official = pkgs.fetchFromGitHub {
    owner = "noctalia-dev";
    repo = "official-plugins";
    rev = "0f2a361af7d3e9fc3f7c23215ac7df2cfbcf9196";
    hash = "sha256-GUr1xrN+TvIHvdQaLsqkOj0JbHKFPJGio+LvE9GZkKo=";
    sparseCheckout = [ "/screen_recorder/" ];
    nonConeMode = true;
  };
  community = pkgs.fetchFromGitHub {
    owner = "noctalia-dev";
    repo = "community-plugins";
    rev = "2aa247e8fcfee57e520048e02eca3e33dfebfe67";
    hash = "sha256-H3/ChTWnJQk7wYaGhOk1QzuNpYaW0YXf3CBqoLAbOak=";
    # The whole repository is over 100 MB of screenshots.
    sparseCheckout = [
      "/global-menu/"
      "/claude-sessions/"
      "/battery-power-management/"
    ];
    nonConeMode = true;
  };
  python = pkgs.python3.withPackages (ps: [
    ps.dbus-python
    ps.pygobject3
  ]);
in
pkgs.runCommand "noctalia-plugins" { } ''
  mkdir $out
  cp -r ${official}/screen_recorder $out/
  cp -r ${community}/{global-menu,claude-sessions,battery-power-management} $out/
  chmod -R u+w $out

  # Give the menu helper its own Python and wtype instead of installing them.
  substituteInPlace $out/global-menu/entries/service.luau \
    --replace-fail '"python3 %s --data' '"PATH=${pkgs.wtype}/bin:$PATH ${python}/bin/python3 %s --data'

  # Use whichever battery exists: these laptops name it BAT0 or BAT1.
  substituteInPlace $out/battery-power-management/service.luau \
    --replace-fail 'return d:match("[^/]+$") or "BAT0"' \
      'd = d:match("[^/]+$") or "BAT0"
    if not noctalia.fileExists("/sys/class/power_supply/" .. d) then d = "BAT1" end
    return d'
''
