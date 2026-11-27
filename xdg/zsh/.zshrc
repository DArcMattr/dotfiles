#!/usr/bin/env zsh
fpath=( ~/.local/share/zsh/site-functions ~/dotfiles/functions $fpath)

COMPLETION_WAITING_DOTS="true"
DISABLE_CORRECTION="true"
KEYTIMEOUT=1
LOCALRC="$(printf "${XDG_CONFIG_HOME:-~/.config}/zsh/local/.rc.${HOSTNAME:=$HOST}")"

source_if_readable() {
  [[ -s "${1}" ]] && source "${1}"
}

if [[ -s "${ZDOTDIR}/.zprezto/init.zsh" ]]; then
  zstyle ':completion:*' accept-exact '*(N)'
  source "${ZDOTDIR}/.zprezto/init.zsh"
fi

if [[ -n ${ZSH_VERSION-} ]]; then
  autoload -U +X bashcompinit && bashcompinit

  if (( $+commands[wp]  )); then
    wpcli_completion="$(wp cli info | awk -F: '$1 ~/^WP-CLI root dir/ {gsub(/^[ \t]+/, "", $2); print $2}')/utils/wp-completion.bash"

    if [[ -r $wpcli_completion ]]; then
      source $wpcli_completion
    fi
  fi

  have() {
    unset have
    (( ${+commands[$1]} )) && have=yes
  }
fi

unsetopt correct
unsetopt correct_all
unsetopt inc_append_history
unsetopt share_history

setopt append_history
setopt auto_cd
setopt auto_resume
setopt complete_aliases
setopt hist_ignore_dups
setopt noflowcontrol
setopt nohup
setopt notify
setopt pushd_ignore_dups

bindkey -v

zstyle ':completion:*' list-colors "${(@s.:.)LS_COLORS}"
autoload -Uz compinit tmuxt set-env unset-env nvrg
compinit -d "${XDG_CACHE_HOME:-$HOME/.cache}/zsh/zcompdump"

umask 002

eval "$(starship init zsh)"

source_if_readable "/etc/aliases.sh"
source_if_readable "${XDG_CONFIG_HOME:-$HOME/.config}/zsh/.aliases"
source_if_readable "${LOCALRC}"
source_if_readable "${SDKMAN_DIR}/bin/sdkman-init.sh"

# Print a random, hopefully interesting, adage.
if (( $+commands[fortune] )); then
  if [[ -t 0 || -t 1 ]]; then
    fortune -s
    print
  fi
fi
