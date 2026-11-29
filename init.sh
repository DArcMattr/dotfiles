#!/usr/bin/env zsh
# vim:ft=zsh
# Phase 2 of the dotfiles install.  Run bootstrap.sh first, then restart the
# shell so ~/.config/zsh/.zshenv is loaded, then run: zsh ~/dotfiles/init.sh
#
# Every step is safe to rerun.  A failed step is logged and the run continues;
# the summary at the end lists failures and sets the exit status.
# TODO: translate to ansible

set -u -o pipefail   # unset variables and pipe failures are errors; no -e,
                     # so one failing tool does not abort the rest

CONTRIB="${HOME}/contrib"
DOTFILES="${HOME}/dotfiles"

# PNPM_HOME is exported by .zshenv.  If it is missing, that file was not
# loaded and PATH, GOBIN and PERL5LIB would all be wrong below.
if [[ -z "${PNPM_HOME:-}" ]]; then
  print -u2 "PNPM_HOME is unset: run bootstrap.sh, restart the shell, then rerun init.sh."
  exit 1
fi

# Keep a log of the whole run so a failure on a fresh machine can be diagnosed.
mkdir -p "${XDG_STATE_HOME:-${HOME}/.local/state}/dotfiles"
exec > >(tee -a "${XDG_STATE_HOME:-${HOME}/.local/state}/dotfiles/init.log") 2>&1

source "${DOTFILES}/init_libs.sh"

typeset -a FAILED

# step NAME CMD...: run one install step, record a failure, keep going
step() {
  local name=$1; shift
  print -- "==> ${name}"
  "$@" || FAILED+=("${name}")
}

summary() {
  if (( ${#FAILED} == 0 )); then
    print "All steps passed."
    return 0
  fi
  print -u2 "Failed steps: ${(j:, :)FAILED}"
  return 1
}

step pnpm     grab_pnpm
step prezto   grab_prezto
step wp-cli   grab_wpcli
step cpan     grab_cpan

# No -c means clone and check out only.  The -n builds (neovim, the vscode
# debuggers, lua-language-server) are still done by hand, see the README.
step ctags    grab_git -d "${CONTRIB}/ctags" -r https://github.com/universal-ctags/ctags.git \
  -c './autogen.sh && ./configure --prefix="${LOCAL}" && make install clean'
step neovim   grab_git -d "${CONTRIB}/neovim" -r https://github.com/neovim/neovim.git
step tmux     grab_git -d "${CONTRIB}/tmux" -r https://github.com/tmux/tmux.git \
  -c './autogen.sh && ./configure --prefix="${LOCAL}" --enable-sixel --with-TERM=tmux-256color && make install clean'
step luarocks grab_git -d "${CONTRIB}/luarocks" -r https://github.com/luarocks/luarocks \
  -c './configure --prefix="${LOCAL}" --with-lua-include=/usr/include/lua5.3 && make install clean'
step vscode-php-debug    grab_git -d "${CONTRIB}/vscode-php-debug" -r https://github.com/xdebug/vscode-php-debug.git
step vscode-js-debug     grab_git -d "${CONTRIB}/vscode-js-debug" -r https://github.com/microsoft/vscode-js-debug.git
step lua-language-server grab_git -d "${CONTRIB}/lua-language-server" -r https://github.com/LuaLS/lua-language-server.git
# jq must exist before grab_go, which parses the Go release feed with it.
step jq       grab_git -d "${CONTRIB}/jq" -r https://github.com/jqlang/jq \
  -c 'git submodule update --init && autoreconf -i && ./configure --prefix="${LOCAL}" --with-oniguruma=builtin && make install-binaries clean'

step composer grab_composer
step rust     grab_rust
step pips     grab_pips   # after rust: uv comes from grab_rust
step go       grab_go
step gems     grab_gems

summary
