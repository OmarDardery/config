{
  pkgs,
  lib,
  config,
  isLaptop,
  ...
}:
let
  display = import ../../lib/display.nix;
in
{
  environment.systemPackages = [
    pkgs.nwg-displays
    pkgs.wl-mirror
  ]
  ++ lib.optionals isLaptop [
    (pkgs.writeShellApplication {
      name = "mirror-laptop";
      runtimeInputs = [
        config.programs.umbriel.package
        pkgs.jq
        pkgs.wl-mirror
      ];
      text = ''
        target=''${1:-}
        outputs=$(umbriel outputs --json)
        panel=$(jq -er --arg make ${lib.escapeShellArg display.laptopMake} --arg model ${lib.escapeShellArg display.laptopModel} '
          [.[] | select(.make == $make and .model == $model and .enabled) | .name]
          | if length == 1 then .[0] else error("Expected one active laptop panel") end
        ' <<< "$outputs")
        if [[ -n "$target" ]]; then
          if ! jq -e --arg out "$target" 'any(.[]; .name == $out and .enabled)' <<< "$outputs" >/dev/null; then
            printf '%s is not active; connect and enable it first.\n' "$target" >&2
            exit 1
          fi
        else
          target=$(jq -r --arg panel "$panel" '
            [.[] | select(.enabled and .name != $panel) | .name] as $ext
            | if ($ext | index("HDMI-A-1")) != null then "HDMI-A-1"
              elif ($ext | length) == 1 then $ext[0]
              else empty end
          ' <<< "$outputs")
          if [[ -z "$target" ]]; then
            printf '%s\n' 'No single external output active; connect a display or pass its name (mirror-laptop OUTPUT).' >&2
            exit 1
          fi
        fi
        exec wl-mirror --fullscreen-output "$target" "$panel"
      '';
    })
  ];
}
