# Kitty, Zsh and the small tools around them.
{
  lib,
  look,
  pkgs,
  ...
}:
let
  findFiles = "fd --type f --hidden --strip-cwd-prefix --exclude .git";
in
{
  programs.zsh = {
    enable = true;
    enableGlobalCompInit = false; # done once, in the home configuration
  };
  users.users.oad.shell = pkgs.zsh;
  environment.sessionVariables.TERMINAL = "kitty";

  environment.systemPackages = with pkgs; [
    curl
    file
    jq
    rsync
    wl-clipboard
    # When something is wrong with a disk, a device or the network.
    dnsutils
    ethtool
    iperf3
    iw
    lshw
    lsof
    nvme-cli
    pciutils
    smartmontools
    strace
    sysstat
    usbutils
    wavemon
  ];
  programs.mtr.enable = true;

  hm = {
    home.packages = with pkgs; [
      fd
      libnotify
      ripgrep
      tealdeer
      trash-cli
    ];

    programs.kitty = {
      enable = true;
      font = {
        name = look.mono;
        size = 14;
      };
      settings = with look.noctalia.dark.terminal; {
        shell = "${pkgs.zsh}/bin/zsh -l";
        cursor_shape = "beam";
        cursor_trail = 1;
        enable_audio_bell = false;
        update_check_interval = 0;
        confirm_os_window_close = -1;
        scrollback_lines = 20000;
        window_padding_width = 12;
        enabled_layouts = "splits,stack,tall";
        tab_bar_style = "powerline";
        tab_powerline_style = "slanted";
        active_tab_background = look.blue;
        active_tab_foreground = look.navy;
        inactive_tab_background = look.raised;
        inactive_tab_foreground = look.muted;
        active_border_color = look.cream;
        inactive_border_color = look.line;
        url_color = look.blue;
        inherit background foreground cursor;
        cursor_text_color = cursor_text;
        selection_background = selection_bg;
        selection_foreground = selection_fg;
        color0 = normal.black;
        color1 = normal.red;
        color2 = normal.green;
        color3 = normal.yellow;
        color4 = normal.blue;
        color5 = normal.magenta;
        color6 = normal.cyan;
        color7 = normal.white;
        color8 = bright.black;
        color9 = bright.red;
        color10 = bright.green;
        color11 = bright.yellow;
        color12 = bright.blue;
        color13 = bright.magenta;
        color14 = bright.cyan;
        color15 = bright.white;
      };
      keybindings = {
        "ctrl+shift+enter" = "launch --cwd=current";
        "ctrl+shift+d" = "combine : goto_layout splits : launch --location=hsplit --cwd=current";
        "ctrl+shift+alt+d" = "combine : goto_layout splits : launch --location=vsplit --cwd=current";
        "ctrl+shift+t" = "launch --type=tab --cwd=current";
        "ctrl+shift+j" = "next_window";
        "ctrl+shift+k" = "previous_window";
        "ctrl+shift+z" = "toggle_layout stack";
        "ctrl+plus" = "change_font_size all +1";
        "ctrl+equal" = "change_font_size all +1";
        "ctrl+minus" = "change_font_size all -1";
        "ctrl+0" = "change_font_size all 0";
      };
    };

    programs.zsh = {
      enable = true;
      history = {
        path = "/home/oad/.zsh_history";
        size = 50000;
        save = 50000;
        share = true;
        ignoreAllDups = true;
        extended = true;
      };
      autosuggestion = {
        enable = true;
        strategy = [
          "history"
          "completion"
        ];
        highlight = "fg=${look.faint}";
      };
      syntaxHighlighting.enable = true;
      initContent = lib.mkMerge [
        # Has to load before the suggestions do.
        (lib.mkOrder 650 "source ${pkgs.zsh-fzf-tab}/share/fzf-tab/fzf-tab.plugin.zsh")
        (builtins.readFile ./terminal.zsh)
      ];
    };

    programs.starship = {
      enable = true;
      settings = {
        command_timeout = 500;
        scan_timeout = 50;
        format = "$username$hostname$directory$git_branch$git_status$nix_shell$jobs$cmd_duration$line_break$character";
        username.format = "[$user@]($style)";
        hostname.format = "[$hostname ]($style)";
        character = {
          success_symbol = "[❯](bold blue)";
          error_symbol = "[❯](bold red)";
        };
        directory = {
          style = "bold white";
          read_only = " 󰌾";
        };
        git_branch = {
          format = " on [$branch]($style)";
          style = "bright-black";
        };
        git_status = {
          format = "([ \\[$all_status$ahead_behind\\]]($style))";
          style = "yellow";
        };
        nix_shell = {
          symbol = "nix";
          format = " via [$symbol]($style)";
          style = "cyan";
        };
        jobs = {
          symbol = "✦";
          format = " [$symbol$number]($style)";
        };
        cmd_duration = {
          format = " took [$duration]($style)";
          style = "bright-black";
        };
      };
    };

    programs.fzf = {
      enable = true;
      defaultCommand = findFiles;
      fileWidget.command = findFiles;
      changeDirWidget.command = "fd --type d --hidden --strip-cwd-prefix --exclude .git";
      defaultOptions = [
        "--height=45%"
        "--layout=reverse"
        "--border"
        "--color=border:${look.line}"
      ];
    };
    programs.zoxide.enable = true;
    programs.bat.enable = true;
    programs.eza = {
      enable = true;
      icons = "auto";
      extraOptions = [ "--group-directories-first" ];
      enableZshIntegration = false;
    };
    programs.btop = {
      enable = true;
      settings = {
        color_theme = "noctalia";
        theme_background = false;
        vim_keys = true;
      };
    };

    home.sessionVariables = {
      MANROFFOPT = "-c";
      MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    };
    home.shellAliases = {
      cconf = "cd ~/config";
      lc = "cd /mnt/storage/Coding";
      cnf = "codium ~/config";
      edit = "sudo -e";
      grep = "grep --color=auto";
      ls = "eza -al";
      la = "eza -a";
      ll = "eza -l";
      lt = "eza --tree --level=2";
      ".." = "cd ..";
      "..." = "cd ../..";
      "...." = "cd ../../..";
      jctl = "journalctl -p 3 -xb";
      failed = "systemctl --failed --no-pager";
      ufailed = "systemctl --user --failed --no-pager";
      tarnow = "tar -acf";
      untar = "tar -xvf";
      history = "fc -l -E 1";
      psmem = "ps auxf | sort -nr -k 4";
      pbcopy = "wl-copy";
      pbpaste = "wl-paste";
      tp = "trash-put";
    };
  };
}
