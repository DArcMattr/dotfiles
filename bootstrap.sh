#!/usr/bin/env bash
# Phase 1 of the dotfiles install: create directories and link dotfiles.
#
# Runs under bash on purpose.  It must work before zsh is configured, and the
# linter named "shellcheck" can check bash (it cannot check zsh).  Safe to
# rerun: correct links are skipped and conflicting real files are moved aside,
# never deleted.
#
# After this finishes, restart the shell so ~/.config/zsh/.zshenv is loaded,
# then run init.sh (phase 2).
set -euo pipefail

DOTFILES="${DOTFILES:-${HOME}/dotfiles}"
CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
STAMP="$(date +%s)"

# link SRC DEST: make DEST a symlink to SRC.
# - Already correct: do nothing.
# - DEST exists as something else: rename it to DEST.bak.<epoch> first.
link() {
  local src=$1 dest=$2
  mkdir -p "$(dirname "${dest}")"
  if [[ -L ${dest} && "$(readlink -f -- "${dest}")" == "$(readlink -f -- "${src}")" ]]; then
    return 0
  fi
  if [[ -e ${dest} || -L ${dest} ]]; then
    mv -- "${dest}" "${dest}.bak.${STAMP}"
    echo "backed up ${dest} -> ${dest}.bak.${STAMP}"
  fi
  ln -s -- "${src}" "${dest}"
  echo "linked ${dest}"
}

# Directories that later steps write into (completions, man pages, state).
mkdir -p \
  "${HOME}/contrib" \
  "${HOME}/.local/bin" \
  "${HOME}/.local/share/zsh/site-functions" \
  "${HOME}/.local/share/man/man1" \
  "${HOME}/.local/state/dotfiles" \
  "${CONFIG_HOME}" \
  "${HOME}/.cache/zsh" \
  "${HOME}/.ssh/hosts" \
  "${HOME}/.ssh/sockets" \
  "${HOME}/.pandoc"

# Files under symlinks/ mirror their path relative to $HOME.  NUL-delimited so
# names with spaces or newlines are handled.
if [[ -d ${DOTFILES}/symlinks ]]; then
  while IFS= read -r -d '' rel; do
    link "${DOTFILES}/symlinks/${rel}" "${HOME}/${rel}"
  done < <(find "${DOTFILES}/symlinks" -type f -printf '%P\0')
fi

# Each directory under xdg/ is linked into the XDG config directory.
while IFS= read -r -d '' dir; do
  link "${dir}" "${CONFIG_HOME}/$(basename "${dir}")"
done < <(find "${DOTFILES}/xdg" -mindepth 1 -maxdepth 1 -type d -print0)

echo
echo "Bootstrap done.  Restart the shell, then run: zsh ${DOTFILES}/init.sh"
