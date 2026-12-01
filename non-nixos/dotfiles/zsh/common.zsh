# Shared Zsh navigation, completion and shell utilities.
setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT
setopt INTERACTIVE_COMMENTS HIST_REDUCE_BLANKS HIST_VERIFY HIST_EXPIRE_DUPS_FIRST HIST_IGNORE_SPACE
setopt BANG_HIST COMPLETE_IN_WORD AUTO_LIST AUTO_MENU

if [[ -o interactive ]]; then
  autoload -Uz up-line-or-beginning-search down-line-or-beginning-search
  zle -N up-line-or-beginning-search
  zle -N down-line-or-beginning-search
  bindkey '^[[A' up-line-or-beginning-search
  bindkey '^[[B' down-line-or-beginning-search
  bindkey '^[OA' up-line-or-beginning-search
  bindkey '^[OB' down-line-or-beginning-search
  # Fish-like history expansion: !! and !$ expand when Space is pressed.
  bindkey ' ' magic-space
  bindkey '^[.' insert-last-word
  bindkey '^[[1;5C' forward-word
  bindkey '^[[1;5D' backward-word
  zmodload zsh/complist
  zstyle ':completion:*' menu select
  # NixLab's Bash completion favors visible, case-insensitive candidates.
  zstyle ':completion:*' group-name ''
  zstyle ':completion:*' verbose yes
  zstyle ':completion:*' completer _complete _match _approximate
  zstyle ':completion:*:approximate:*' max-errors 'reply=(1)'
  zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
  zstyle ':completion:*' squeeze-slashes yes
  zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
  zstyle ':completion:*:descriptions' format '%F{cyan}%d%f'
fi
if (( $+commands[eza] )); then
  alias ls='eza -al --icons=auto --group-directories-first'
  alias la='eza -a --icons=auto --group-directories-first'
  alias ll='eza -l --icons=auto --group-directories-first'
  alias lt='eza --tree --level=2 --icons=auto --group-directories-first'
  alias lta='eza -aT --icons=auto --group-directories-first'
  alias ldot="eza -a --icons=auto | grep '^[.]'"
else
  alias ll='ls -lah'
fi
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'
alias .....='cd ../../../..'
alias ......='cd ../../../../..'
alias jctl='journalctl -p 3 -xb'
alias failed='systemctl --failed --no-pager'
alias ufailed='systemctl --user --failed --no-pager'
alias tarnow='tar -acf'
alias untar='tar -xvf'
# Zsh native history with explicit timestamps.
alias history='fc -l -E 1'
alias psmem='ps auxf | sort -nr -k 4'
alias psmem10='ps auxf | sort -nr -k 4 | head -10'
if (( $+commands[wl-copy] )); then
  alias pbcopy='wl-copy'
  alias pbpaste='wl-paste'
fi
if (( $+commands[trash-put] )); then
  alias tp='trash-put'
fi
mkcd() {
  if (( $# != 1 )); then
    print -u2 'Usage: mkcd DIR'
    return 2
  fi
  mkdir -p -- "$1" && cd -- "$1"
}
open() {
  local target="${1:-.}"
  if (( $+commands[xdg-open] )); then
    xdg-open "$target" >/dev/null 2>&1 &|
  else
    print -u2 'open: xdg-open not found'
    return 1
  fi
}
extract() {
  if (( $# != 1 )) || [[ ! -f "$1" ]]; then
    print -u2 'Usage: extract ARCHIVE'
    return 2
  fi
  case "$1" in
    *.tar.bz2|*.tbz2) tar -xjf "$1" ;;
    *.tar.gz|*.tgz) tar -xzf "$1" ;;
    *.tar.xz|*.txz) tar -xJf "$1" ;;
    *.tar.zst|*.tzst) tar --zstd -xf "$1" ;;
    *.tar) tar -xf "$1" ;;
    *.zip) unzip -- "$1" ;;
    *.7z) 7zz x -- "$1" ;;
    *.gz) gunzip -- "$1" ;;
    *.bz2) bunzip2 -- "$1" ;;
    *.xz) unxz -- "$1" ;;
    *) print -u2 "extract: unsupported format: $1"; return 1 ;;
  esac
}
backup() {
  if (( $# != 1 )); then
    print -u2 'Usage: backup FILE'
    return 2
  fi
  cp -a -- "$1" "$1.bak"
}
copy() {
  if (( $# == 2 )) && [[ -d "$1" ]]; then
    command cp -R -- "$1" "$2"
  else
    command cp -- "$@"
  fi
}

# CachyOS Fish's 'done' behavior without an additional Zsh plugin.
# Report long-running non-interactive commands when desktop notifications exist.
if [[ -o interactive && ( -n ${WAYLAND_DISPLAY:-} || -n ${DISPLAY:-} ) ]] &&
   (( $+commands[notify-send] )); then
  zmodload zsh/datetime
  autoload -Uz add-zsh-hook
  typeset -gF _cachy_command_started=0
  typeset -g _cachy_command_name=''
  _cachy_notify_start() {
    _cachy_command_started=$EPOCHREALTIME
    _cachy_command_name=${1%% *}
  }
  _cachy_notify_finish() {
    local exit_code=$?
    (( _cachy_command_started > 0 )) || return 0
    local -F elapsed=$(( EPOCHREALTIME - _cachy_command_started ))
    _cachy_command_started=0
    (( elapsed >= 10 )) || return 0
    case "$_cachy_command_name" in
      nvim|vim|vi|nano|less|man|btop|htop|top|lazygit|ssh|mosh|tmux|watch|claude|fg|bg|fzf)
        return 0
        ;;
    esac
    local state='Finished' urgency='low'
    if (( exit_code != 0 )); then
      state='Failed'
      urgency='normal'
    fi
    notify-send -u "$urgency" -- 'Terminal command' "${_cachy_command_name}: ${state} (${elapsed%.*}s)" >/dev/null 2>&1 &|
    return 0
  }
  add-zsh-hook preexec _cachy_notify_start
  add-zsh-hook precmd _cachy_notify_finish
fi
