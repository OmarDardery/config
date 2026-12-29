setopt AUTO_CD AUTO_PUSHD PUSHD_IGNORE_DUPS PUSHD_SILENT INTERACTIVE_COMMENTS
setopt HIST_REDUCE_BLANKS HIST_VERIFY HIST_EXPIRE_DUPS_FIRST HIST_IGNORE_SPACE COMPLETE_IN_WORD

# Up and Down search for what is already typed.
autoload -Uz up-line-or-beginning-search down-line-or-beginning-search add-zsh-hook
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey '^[[A' up-line-or-beginning-search
bindkey '^[OA' up-line-or-beginning-search
bindkey '^[[B' down-line-or-beginning-search
bindkey '^[OB' down-line-or-beginning-search
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word
bindkey '^[.' insert-last-word
bindkey ' ' magic-space          # !! and !$ expand when you press Space
bindkey '^@' autosuggest-accept  # Ctrl+Space, like Right or End

# Completion ignores case, forgives one typo, and shows previews for cd.
zstyle ':completion:*' completer _complete _match _approximate
zstyle ':completion:*:approximate:*' max-errors 1
zstyle ':completion:*' matcher-list 'm:{a-zA-Z}={A-Za-z}' 'r:|[._-]=* r:|=*'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':fzf-tab:*' switch-group ',' '.'
zstyle ':fzf-tab:*' use-fzf-default-opts yes
zstyle ':fzf-tab:*' fzf-flags --height=45% --border
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -a --color=always --icons=auto -- "$realpath" 2>/dev/null'

mkcd() { mkdir -p -- "$1" && cd -- "$1" }
open() { xdg-open "${1:-.}" >/dev/null 2>&1 &| }
backup() { cp -a -- "$1" "$1.bak" }

extract() {
  case "$1" in
    *.tar.*|*.tar|*.tgz|*.tbz2|*.txz|*.tzst) tar -xf "$1" ;;
    *.gz) gunzip -- "$1" ;;
    *.bz2) bunzip2 -- "$1" ;;
    *.xz) unxz -- "$1" ;;
    *) 7zz x -- "$1" ;;
  esac
}

# A notification when a command took longer than ten seconds.
zmodload zsh/datetime
typeset -gF _started=0
_long_start() { _started=$EPOCHREALTIME _command=${1%% *} }
_long_end() {
  local exit_code=$? seconds=$(( int(EPOCHREALTIME - _started) ))
  (( _started > 0 )) && _started=0 && (( seconds >= 10 )) || return 0
  case "$_command" in
    vim|vi|nano|less|man|btop|htop|top|ssh|tmux|watch|claude|fg|bg|fzf) return 0 ;;
  esac
  local word=Finished; (( exit_code )) && word=Failed
  notify-send -u low -- "$_command" "$word after ${seconds}s" >/dev/null 2>&1 &|
}
zmodload zsh/mathfunc
add-zsh-hook preexec _long_start
add-zsh-hook precmd _long_end
