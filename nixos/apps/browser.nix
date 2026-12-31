# Zen, the default browser: its pinned sites and colors.
{
  config,
  inputs,
  lib,
  look,
  pkgs,
  ...
}:
let
  profile = "/home/oad/.config/zen/default";

  # The pinned sites, in order. This repository is public, so home pages only.
  sites = [
    (site "Canvas" "https://eui.instructure.com/")
    (site "Gmail" "https://mail.google.com/")
    (site "Duet" "https://claude.ai/duet")
    (site "Claude" "https://claude.ai/")
    (site "GitHub" "https://github.com/")
    (site "YouTube" "https://www.youtube.com/")
  ];
  site = name: url: { inherit name url; };
  space = "{${config.hm.programs.zen-browser.profiles.default.spaces.Home.id}}";

  # Zen keeps its space and pins in a file of its own, which can only be written
  # while it is closed. So the declared ones are written before every start. Zen
  # closes tabs of a space that is gone, so all tabs move to the one space first.
  zen-tabs = pkgs.writeShellApplication {
    name = "zen-tabs";
    runtimeInputs = with pkgs; [
      jq
      mozlz4a
    ];
    text = ''
      sessions=${profile}/zen-sessions.jsonlz4
      mkdir -p ${profile}
      [[ -e "$sessions" ]] || mozlz4a <(printf '{}') "$sessions"
      new=$(mktemp -d)
      trap 'rm -r "$new"' EXIT
      mozlz4a -d "$sessions" "$new/old"
      jq '(.tabs[]? | select(.zenEssential != true)).zenWorkspace = "${space}"
        | (.folders[]?).workspaceId = "${space}"' "$new/old" >"$new/json"
      mozlz4a "$new/json" "$sessions"
      VERBOSE_ECHO=: bash ${pkgs.writeText "zen-spaces" config.hm.home.activation.zen-browser-default.data}
    '';
  };
  zen = lib.hiPrio (
    pkgs.writeShellApplication {
      name = "zen-beta";
      text = ''
        # The lock check covers a second window: that opens in the running Zen.
        lock=$(stat -c %i ${profile}/.parentlock 2>/dev/null || true)
        if [[ -z "$lock" ]] || ! grep -q ":$lock " /proc/locks; then
          ${lib.getExe zen-tabs} || true
        fi
        # Without a profile named, Zen would prefer an old ~/.zen folder.
        exec ${lib.getExe' config.hm.programs.zen-browser.finalPackage "zen-beta"} --profile ${profile} "$@"
      '';
    }
  );
in
{
  environment.sessionVariables.BROWSER = "zen-beta";
  system.build.zen-tabs = zen-tabs; # for the tests

  hm = {
    imports = [ inputs.zen-browser.homeModules.beta ];
    home.packages = [ zen ];

    programs.zen-browser = {
      enable = true;
      policies = {
        DisableAppUpdate = true;
        DisableTelemetry = true;
        DisableFirefoxStudies = true;
        DontCheckDefaultBrowser = true;
        OverrideFirstRunPage = "";
        OverridePostUpdatePage = "";
        # Netflix and Spotify.
        EncryptedMediaExtensions.Enabled = true;
      };
      profiles.default = {
        id = 0;
        isDefault = true;

        # Only this space. Tabs you pin yourself stay.
        spacesForce = true;
        spaces.Home = {
          icon = "chrome://browser/skin/zen-icons/selectable/star.svg";
          pins = lib.listToAttrs (
            lib.imap1 (position: { name, url }: lib.nameValuePair name { inherit position url; }) sites
          );
        };

        settings = {
          "zen.view.use-single-toolbar" = true;
          # Dark for Zen and for pages that offer both.
          "zen.view.window.scheme" = 0;
          "layout.css.prefers-color-scheme.content-override" = 0;
          "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
          # No welcome tour, release notes or default-browser question.
          "zen.welcome-screen.seen" = true;
          "zen.updates.show-update-notification" = false;
          "startup.homepage_welcome_url" = "";
          "startup.homepage_welcome_url.additional" = "";
          "browser.aboutwelcome.enabled" = false;
          "browser.shell.checkDefaultBrowser" = false;
        };

        userChrome = with look; ''
          :root {
            --zen-primary-color: ${blue} !important;
            --zen-colors-primary: ${black} !important;
            --zen-colors-secondary: ${raised} !important;
            --zen-colors-tertiary: ${black} !important;
            --zen-colors-border: ${line} !important;
            --zen-colors-input-bg: ${raised} !important;
            --zen-dialog-background: ${raised} !important;
            --zen-main-browser-background: ${black} !important;
            --zen-main-browser-background-old: ${black} !important;
            --zen-main-browser-background-toolbar: ${black} !important;
            --zen-themed-toolbar-bg: ${black} !important;
            --zen-urlbar-background: ${raised} !important;
            --toolbar-bgcolor: ${black} !important;
            --toolbar-color: ${cream} !important;
            --toolbox-textcolor: ${cream} !important;
            --toolbar-field-color: ${cream} !important;
            --toolbar-field-focus-color: ${cream} !important;
            --toolbarbutton-icon-fill: ${muted} !important;
            --sidebar-text-color: ${cream} !important;
            --lwt-text-color: ${cream} !important;
            --lwt-sidebar-background-color: ${black} !important;
            --lwt-sidebar-text-color: ${cream} !important;
            --tab-selected-textcolor: ${cream} !important;
            --arrowpanel-background: ${raised} !important;
            --arrowpanel-color: ${cream} !important;
            --arrowpanel-border-color: ${line} !important;
          }
          #navigator-toolbox, #zen-browser-background, #zen-appcontent-navbar-container {
            background: ${black} !important;
          }
          .tabbrowser-tab[selected] .tab-background { background: ${active} !important; }
          .tabbrowser-tab:not([selected]):hover .tab-background { background: ${hover} !important; }
          .urlbar-background { background: ${raised} !important; border: 1px solid ${line} !important; }
        '';
        userContent = with look; ''
          @-moz-document url-prefix("about:") {
            :root {
              --background-color-canvas: ${desktop} !important;
              --in-content-page-background: ${desktop} !important;
              --in-content-page-color: ${cream} !important;
              --in-content-box-background: ${raised} !important;
              --in-content-primary-button-background: ${blue} !important;
              --in-content-primary-button-text-color: ${navy} !important;
              --color-accent-primary: ${blue} !important;
              --newtab-background-color: ${desktop} !important;
              --newtab-background-color-secondary: ${raised} !important;
              --newtab-text-primary-color: ${cream} !important;
            }
          }
        '';
      };
    };
  };
}
