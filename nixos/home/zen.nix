# Zen: the default browser, and the small Claude Duet window.
# Zen must be closed while a rebuild changes spaces or pins; `build` warns.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  theme = "${config.xdg.stateHome}/noctalia/theme";
  templates = "https://raw.githubusercontent.com/noctalia-dev/community-templates/9ba06f18ec859a301fd27d96e52333ccd01101eb/zen-browser";
  icon = name: "chrome://browser/skin/zen-icons/selectable/${name}.svg";
  # Public home pages only: this repository is public.
  pins = lib.imap1 (
    position: pin: {
      inherit (pin) name;
      value = {
        inherit (pin) url;
        inherit position;
      };
    }
  );
  space = position: iconName: entries: {
    inherit position;
    icon = icon iconName;
    pins = builtins.listToAttrs (pins entries);
  };
  page = name: url: { inherit name url; };
  userContent = ''@import url("file://${theme}/zen-userContent.css");'';
  userChrome = ''
    @import url("file://${theme}/zen-userChrome.css");
    /* The selected tab is raised, not grey. */
    .tabbrowser-tab[selected] .tab-background {
      background: ${(import ./palette.nix).line} !important;
    }
  '';
  shared = {
    # Load the colors Noctalia renders from palette.nix.
    "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
    # The palette is dark only, for Zen itself and for pages that offer both.
    "zen.view.window.scheme" = 0;
    "layout.css.prefers-color-scheme.content-override" = 0;
    # Start clean: no welcome tour, release notes or update pop-ups.
    "zen.welcome-screen.seen" = true;
    "zen.updates.show-update-notification" = false;
    "startup.homepage_welcome_url" = "";
    "startup.homepage_welcome_url.additional" = "";
    "browser.aboutwelcome.enabled" = false;
    "browser.shell.checkDefaultBrowser" = false;
  };
in
{
  programs.zen-browser = {
    enable = true;
    policies = {
      DisableAppUpdate = true;
      DisableTelemetry = true;
      DisableFirefoxStudies = true;
      DontCheckDefaultBrowser = true;
      OverrideFirstRunPage = "";
      OverridePostUpdatePage = "";
      # DRM video (Netflix, Spotify). Zen downloads Widevine on first use.
      EncryptedMediaExtensions.Enabled = true;
      ExtensionSettings."uBlock0@raymondhill.net" = {
        install_url = "https://addons.mozilla.org/firefox/downloads/latest/ublock-origin/latest.xpi";
        installation_mode = "force_installed";
        default_area = "navbar";
        private_browsing = true;
      };
    };
    profiles.default = {
      id = 0;
      isDefault = true;
      settings = shared // {
        # Vertical tabs with the address bar above them. Ctrl+S switches to compact
        # mode, which hides both until you point at the edge.
        "zen.view.use-single-toolbar" = true;
      };
      inherit userChrome userContent;
      # Exactly these spaces: one made by hand in Zen goes at the next rebuild.
      # Tabs you pin yourself stay.
      spacesForce = true;
      spaces = {
        Uni = space 1 "school" [
          (page "Canvas" "https://canvas.instructure.com/")
          (page "Gmail" "https://mail.google.com/")
        ];
        Build = space 2 "code" [
          (page "GitHub" "https://github.com/")
          (page "Claude" "https://claude.ai/")
        ];
        Homelab = space 3 "terminal" [ ];
        Fun = space 4 "game-controller" [
          (page "YouTube" "https://www.youtube.com/")
        ];
      };
    };
    # Claude Duet: a separate profile without tabs or address bar. Umbriel opens
    # it in a scratchpad on first use (umbriel.nix), never at login.
    profiles.duet = {
      id = 1;
      settings = shared // {
        "browser.startup.page" = 1;
        "browser.startup.homepage" = "https://claude.ai/messages";
        "browser.sessionstore.resume_from_crash" = false;
        "browser.tabs.warnOnClose" = false;
      };
      userChrome = userChrome + builtins.readFile ../assets/zen-duet.css;
      inherit userContent;
    };
  };

  # Noctalia's community template, pinned like VSCodium's.
  programs.noctalia.settings.theme.templates.user = {
    zen-chrome = {
      input_path = "${pkgs.fetchurl {
        url = "${templates}/zen-userChrome.css";
        hash = "sha256-ruDrwSsVCU0yDDRtNJ5A8dsTIKuLbVeKyZSabm8CbUA=";
      }}";
      output_path = "${theme}/zen-userChrome.css";
    };
    zen-content = {
      input_path = "${pkgs.fetchurl {
        url = "${templates}/zen-userContent.css";
        hash = "sha256-dMlYPj9WgFZw64Bh0r7sE3n/StfMy8FCNhyQmZSG9BI=";
      }}";
      output_path = "${theme}/zen-userContent.css";
    };
  };
}
