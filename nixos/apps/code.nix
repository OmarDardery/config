# Writing code. Compilers and libraries do not belong here: each project has a
# shell.nix, which VSCodium and the terminal load by themselves (`newshell` adds one).
{
  inputs,
  look,
  pkgs,
  ...
}:
let
  token = scope: foreground: {
    inherit scope;
    settings = { inherit foreground; };
  };
in
{
  # Extensions that Nixpkgs does not have.
  nixpkgs.overlays = [ inputs.nix-vscode-extensions.overlays.default ];
  # Programs that were not built for NixOS, such as the extensions' own helpers.
  programs.nix-ld.enable = true;

  hm = {
    home.packages = [ pkgs.claude-code ];

    programs.direnv = {
      enable = true;
      nix-direnv.enable = true;
    };
    home.shellAliases.newshell = "cp --update=none ~/config/templates/project/{shell.nix,.envrc} . && direnv allow";

    programs.vscodium = {
      enable = true;
      # Extensions are exactly these, and update with everything else.
      mutableExtensionsDir = false;
      profiles.default = {
        enableUpdateCheck = false;
        enableExtensionUpdateCheck = false;
        extensions = [
          pkgs.vscode-extensions.anthropic.claude-code
          pkgs.vscode-extensions.mkhl.direnv
          pkgs.nix-vscode-extensions.open-vsx-release.google.google-antigravity
        ];
        userSettings = {
          "editor.cursorSurroundingLines" = 8;
          "editor.fontFamily" = "'${look.mono}', monospace";
          "editor.fontSize" = 14;
          "editor.formatOnSave" = true;
          "editor.lineNumbers" = "relative";
          "editor.minimap.enabled" = false;
          "files.insertFinalNewline" = true;
          "files.trimTrailingWhitespace" = true;
          "telemetry.telemetryLevel" = "off";
          "terminal.integrated.defaultProfile.linux" = "zsh";
          "terminal.integrated.scrollback" = 10000;
          "window.titleBarStyle" = "custom";

          "workbench.colorTheme" = "Default Dark Modern";
          "workbench.colorCustomizations" = with look; {
            "foreground" = cream;
            "descriptionForeground" = muted;
            "icon.foreground" = muted;
            "focusBorder" = cream;
            "selection.background" = selection;
            "editor.background" = desktop;
            "editor.foreground" = cream;
            "editor.selectionBackground" = selection;
            "editor.lineHighlightBackground" = raised;
            "editor.lineHighlightBorder" = raised;
            "editorCursor.foreground" = blue;
            "editorLineNumber.foreground" = faint;
            "editorLineNumber.activeForeground" = cream;
            "editorIndentGuide.background1" = hover;
            "editorIndentGuide.activeBackground1" = active;
            "editorWidget.background" = raised;
            "editorWidget.border" = line;
            "editorHoverWidget.background" = raised;
            "editorSuggestWidget.background" = raised;
            "editorSuggestWidget.selectedBackground" = hover;
            "editorGroupHeader.tabsBackground" = black;
            "editorGroup.border" = line;
            "tab.activeBackground" = desktop;
            "tab.activeForeground" = cream;
            "tab.activeBorderTop" = cream;
            "tab.inactiveBackground" = black;
            "tab.inactiveForeground" = muted;
            "tab.border" = black;
            "editorGroupHeader.tabsBorder" = line;
            "titleBar.activeBackground" = black;
            "titleBar.activeForeground" = cream;
            "titleBar.inactiveBackground" = black;
            "titleBar.inactiveForeground" = muted;
            "titleBar.border" = line;
            "activityBar.background" = black;
            "activityBar.foreground" = cream;
            "activityBar.inactiveForeground" = faint;
            "activityBar.border" = line;
            "activityBarBadge.background" = blue;
            "activityBarBadge.foreground" = navy;
            "sideBar.background" = black;
            "sideBar.foreground" = muted;
            "sideBar.border" = line;
            "sideBarTitle.foreground" = cream;
            "sideBarSectionHeader.background" = black;
            "sideBarSectionHeader.foreground" = cream;
            "statusBar.background" = black;
            "statusBar.foreground" = muted;
            "statusBar.border" = line;
            "statusBar.noFolderBackground" = black;
            "statusBarItem.remoteBackground" = black;
            "statusBarItem.remoteForeground" = muted;
            "panel.background" = black;
            "panel.border" = line;
            "panelTitle.activeBorder" = cream;
            "list.activeSelectionBackground" = hover;
            "list.activeSelectionForeground" = cream;
            "list.inactiveSelectionBackground" = raised;
            "list.hoverBackground" = raised;
            "list.highlightForeground" = blue;
            "input.background" = raised;
            "input.border" = line;
            "input.foreground" = cream;
            "input.placeholderForeground" = muted;
            "dropdown.background" = raised;
            "dropdown.border" = line;
            "quickInput.background" = raised;
            "menu.background" = raised;
            "menu.border" = line;
            "menu.selectionBackground" = hover;
            "notifications.background" = raised;
            "notifications.border" = line;
            "button.background" = blue;
            "button.foreground" = navy;
            "button.secondaryBackground" = hover;
            "button.secondaryForeground" = cream;
            "badge.background" = blue;
            "badge.foreground" = navy;
            "textLink.foreground" = blue;
            "progressBar.background" = blue;
            "terminal.background" = desktop;
            "terminal.foreground" = cream;
            "terminal.ansiBlack" = hover;
            "terminal.ansiRed" = red;
            "terminal.ansiGreen" = green;
            "terminal.ansiYellow" = yellow;
            "terminal.ansiBlue" = blue;
            "terminal.ansiMagenta" = magenta;
            "terminal.ansiCyan" = cyan;
          };
          "editor.tokenColorCustomizations".textMateRules = with look; [
            (token "comment" muted)
            (token [ "string" "constant.other.symbol" ] green)
            (token [ "constant.numeric" "constant.language" "constant.character" ] yellow)
            (token [ "keyword" "storage" "keyword.operator.logical" ] magenta)
            (token [ "entity.name.function" "support.function" ] blue)
            (token [ "entity.name.type" "entity.name.class" "support.type" "support.class" ] cyan)
            (token [ "variable" "punctuation" "keyword.operator" ] cream)
            (token "entity.name.tag" red)
          ];
        };
      };
    };

    programs.git = {
      enable = true;
      ignores = [
        "*~"
        "*.swp"
        ".direnv/"
      ];
      settings = {
        user = {
          name = "OmarDardery";
          email = "oadardery@gmail.com";
        };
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
        merge.conflictStyle = "zdiff3";
        commit.verbose = true;
        branch.sort = "-committerdate";
      };
    };
  };
}
