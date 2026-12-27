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
    hash = "sha256-xA6q0M9BaVywTgiOOgWi2LNg7HEaD0GFVfaud6Ubzis=";
    # The whole repository is over 100 MB of screenshots.
    sparseCheckout = [
      "/claude-sessions/"
      "/battery-power-management/"
    ];
    nonConeMode = true;
  };
in
pkgs.runCommand "noctalia-plugins" { } ''
    mkdir $out
    cp -r ${official}/screen_recorder $out/
    cp -r ${community}/{claude-sessions,battery-power-management} $out/
    chmod -R u+w $out

    # Use whichever battery exists: these laptops name it BAT0 or BAT1.
    substituteInPlace $out/battery-power-management/service.luau \
      --replace-fail 'return d:match("[^/]+$") or "BAT0"' \
        'd = d:match("[^/]+$") or "BAT0"
      if not noctalia.fileExists("/sys/class/power_supply/" .. d) then d = "BAT1" end
      return d'

    # Battery: poll less, and only when there is something to follow. As shipped the
    # recorder starts a process every two seconds even when nothing records.
    substituteInPlace $out/screen_recorder/recorder_service.luau \
      --replace-fail '    stateGeneration += 1
  ' '    stateGeneration += 1
      noctalia.setUpdateInterval(if nextState == "idle" then 60000 else 250)
  ' \
      --replace-fail '    tickCount += 1
  ' '    tickCount += 1
      if state == "idle" then noctalia.setUpdateInterval(60000) end
  '
    # Sessions every 10 s instead of 2, other devices every 5 minutes instead of 1.
    substituteInPlace $out/claude-sessions/service.luau \
      --replace-fail 'noctalia.setUpdateInterval(2000)' 'noctalia.setUpdateInterval(10000)' \
      --replace-fail 'local SLOW_EVERY = 30' 'local SLOW_EVERY = 6' \
      --replace-fail 'local REMOTE_MS = 60000' 'local REMOTE_MS = 300000'
    # Watts every 10 s, power mode every 30 s. powerprofilesctl is a Python program;
    # ask the daemon directly instead of starting it each time.
    substituteInPlace $out/battery-power-management/service.luau \
      --replace-fail 'local POLL_MS = 5000' 'local POLL_MS = 10000' \
      --replace-fail '"powerprofilesctl get"' \
        "[[busctl get-property net.hadess.PowerProfiles /net/hadess/PowerProfiles net.hadess.PowerProfiles ActiveProfile | cut -d '\"' -f 2]]"
''
