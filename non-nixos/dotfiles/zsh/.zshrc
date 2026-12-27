# Keep Nix available for activation commands and project development tools.
if [[ -r /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
elif [[ -r $HOME/.nix-profile/etc/profile.d/nix.sh ]]; then
  source "$HOME/.nix-profile/etc/profile.d/nix.sh"
fi
# Load Home Manager environment variables, including native Linux integration.
[[ ! -r $HOME/.nix-profile/etc/profile.d/hm-session-vars.sh ]] || source "$HOME/.nix-profile/etc/profile.d/hm-session-vars.sh"
# Home Manager supplies the desktop apps and optional shell integrations.
typeset -U path
path=("$HOME/.local/bin" $path)
export EDITOR=${EDITOR:-nano}
HISTFILE=${ZDOTDIR:-$HOME}/.zsh_history
HISTSIZE=50000
SAVEHIST=50000
setopt HIST_IGNORE_ALL_DUPS SHARE_HISTORY INTERACTIVE_COMMENTS EXTENDED_HISTORY
bindkey -e
autoload -Uz compinit
_zcompdump="${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"
mkdir -p -- "${_zcompdump:h}"
# Reuse the cached completion dump when refreshed within the last 24 hours.
if [[ ! -f $_zcompdump ]] || () { (( $# )) } $_zcompdump(Nmh+24); then
  compinit -d "$_zcompdump"
else
  compinit -C -d "$_zcompdump"
fi
unset _zcompdump

alias build=config-apply
alias up='config-apply --update'
# Share completion, navigation and aliases with NixOS.
[[ ! -r ${XDG_CONFIG_HOME:-$HOME/.config}/zsh/common.zsh ]] ||
  source "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/common.zsh"

# Native distro packages remain optional: no Nix-owned shell binaries.
for plugin in /usr/share/zsh/plugins/fzf-tab/fzf-tab.plugin.zsh \
              /usr/share/fzf-tab/fzf-tab.plugin.zsh; do
  if [[ -r "$plugin" ]] && (( $+commands[fzf] )); then
    source "$plugin"
    zstyle ':fzf-tab:*' switch-group ',' '.'
    zstyle ':fzf-tab:*' fzf-flags --height=45% --border
    if (( $+commands[eza] )); then
      zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -a --color=always --icons=auto -- "$realpath" 2>/dev/null'
    fi
    break
  fi
done
typeset -ga ZSH_AUTOSUGGEST_STRATEGY=(history completion)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#7c8493'
for plugin in /usr/share/zsh/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh \
              /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh; do
  if [[ -r "$plugin" ]]; then
    source "$plugin"
    bindkey '^@' autosuggest-accept
    break
  fi
done
if (( $+commands[fzf] )); then
  source <(fzf --zsh 2>/dev/null)
fi
if (( $+commands[starship] )); then eval "$(starship init zsh)"; fi
if (( $+commands[zoxide] )); then eval "$(zoxide init zsh)"; fi
if (( $+commands[direnv] )); then eval "$(direnv hook zsh)"; fi
# Keep machine-specific additions outside the managed defaults.
[[ ! -f ${ZDOTDIR:-$HOME}/.zshrc.local ]] || source "${ZDOTDIR:-$HOME}/.zshrc.local"
