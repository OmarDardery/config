# Projectors and second screens: the Super+P menu, by cable or wireless.
{ look, pkgs, ... }:
let
  project = pkgs.writeShellApplication {
    name = "project";
    runtimeInputs = with pkgs; [
      gnome-network-displays
      jq
      systemd
      wl-mirror
    ];
    text = ''
      is_laptop='.model == "${look.screen.model}"'
      laptop=$(umbriel outputs --json | jq -r "first(.[] | select($is_laptop)) | .name")
      other=$(umbriel outputs --json | jq -r "first(.[] | select($is_laptop | not)) | .name")

      # Mirroring, or keeping the laptop's screen off, lasts as long as this service.
      # However it ends, the laptop's screen comes back.
      hold() {
        systemd-run --user --quiet --collect --unit=project \
          --setenv=PATH="$PATH" --setenv=WAYLAND_DISPLAY="$WAYLAND_DISPLAY" \
          --setenv=UMBRIEL_SOCKET="''${UMBRIEL_SOCKET:-}" \
          --property=ExecStopPost="$(command -v umbriel) msg output-enable $laptop" "$@"
      }

      case "''${1%%$'\t'*}" in
        list)
          if [[ -n "$other" ]]; then
            printf '%s\t%s\n' \
              "Same on both" "The projector shows what the laptop shows" \
              "Extend" "The projector is a second desktop, workspace 6" \
              "Projector only" "The laptop's screen is off until you unplug" \
              "Laptop only" "The projector is off"
          fi
          printf '%s\t%s\n' "Wireless screen" "Miracast TVs, projectors and adapters nearby"
          [[ -n "$other" ]] || printf '%s\t%s\n' "No cable connected" "Plug in a projector to mirror or extend"
          ;;
        "Same on both" | "Extend" | "Projector only" | "Laptop only")
          systemctl --user --quiet stop project 2>/dev/null || true
          umbriel msg output-enable "$laptop"
          [[ -n "$other" ]] || exit 0
          case "$1" in
            Laptop*) umbriel msg output-disable "$other" ;;
            *) umbriel msg output-enable "$other" ;;
          esac
          case "$1" in
            Same*) hold wl-mirror --fullscreen-output "$other" "$laptop" ;;
            Projector*) hold "$0" alone ;;
          esac
          ;;
        alone)
          umbriel msg output-disable "$laptop"
          # Ends when no other screen is left.
          jq -n "first(inputs | select(.data | any(.[]; .enabled and ($is_laptop | not)) | not)) | empty" \
            < <(umbriel subscribe outputs)
          ;;
        "Wireless screen") exec gnome-network-displays ;;
      esac
    '';
  };
in
{
  environment.systemPackages = [
    pkgs.nwg-displays
    pkgs.gnome-network-displays
    project
  ];

  # Finds wireless screens on the same network. The laptop does not announce itself.
  services.avahi.enable = true;
  # A wireless screen calls back here for the picture; nothing listens until you cast.
  networking.firewall = {
    allowedTCPPorts = [ 7236 ];
    interfaces."p2p-*".allowedUDPPorts = [ 67 ]; # its address, over Wi-Fi Direct
  };

  hm.programs.noctalia.settings.shell.launcher.dmenu.entry.screens = {
    label = "Screens";
    prefix = "screen";
    glyph = "cast";
    command = "project list";
    exec = "project {selection}";
  };
}
