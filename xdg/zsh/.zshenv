[ -f /etc/environment ] && . /etc/environment

skip_global_compinit=1

export LC_COLLATE=C
export XDG_CONFIG_HOME="${XDG_CONFIG_HOME:-${HOME}/.config}"
export LOCAL="${HOME}/.local"
export PERL_MB_OPT="--install_base '${LOCAL}'";
export PERL_MM_OPT="INSTALL_BASE='${LOCAL}'";
export PNPM_HOME="${LOCAL}/share/pnpm"
export SUDO_EDITOR="${HOME}/.local/bin/nvim"

if (( $+commands[clang] && $+commands[clang++] )); then
  export CC=clang
  export CXX=clang++
fi

# Ensure path arrays do not contain duplicates.
typeset -gU cdpath fpath gobin gopath mailpath manpath path

# Tie the Perl arrays to their environment variables (-T) and export them
# (-x).  Plain arrays named perl5lib and perl_local_lib_root are NOT linked to
# PERL5LIB and PERL_LOCAL_LIB_ROOT, so Perl would never see them.
typeset -gTUx PERL5LIB perl5lib
typeset -gTUx PERL_LOCAL_LIB_ROOT perl_local_lib_root

if which ruby >/dev/null && which gem >/dev/null; then
  gem_path="$(ruby -e 'puts Gem.user_dir')/bin"
fi

# The next three directories are added even if they do not exist yet.  On a
# fresh machine the install scripts create them after the shell restart, and a
# nonexistent PATH entry is harmless.
php_path="${XDG_CONFIG_HOME}/composer/vendor/bin"

gopath="${HOME}/go"
gobin="${gopath}/bin"
export GOPATH="${gopath}"
export GOBIN="${gobin}"

cargo_path="${HOME}/.cargo/bin"

if [[ -x "${HOME}/.cabal/bin" ]]; then
  haskell_path="${HOME}/.cabal/bin"
fi

case ":$PATH:" in
  *":$PNPM_HOME/bin:"*) ;;
  *) local pnpm_bin="${PNPM_HOME}/bin"
esac

# Set the the list of directories that cd searches.
cdpath=(
  $cdpath
)

# Set the list of directories that Zsh searches for programs.
path=(
  $gobin
  $cargo_path
  $php_path
  $gem_path
  $haskell_path
  $pnpm_bin
  ${LOCAL}/bin
  /usr/local/{,s}bin
  /usr/{,s}bin
  /{,s}bin
  $path
)

# Use the arrays ($perl5lib), not the joined variables, to keep earlier entries.
perl5lib=(
  ${LOCAL}/lib/perl5
  $perl5lib
)

perl_local_lib_root=(
  ${LOCAL}
  $perl_local_lib_root
)

if [[ -d ${HOME}/.sdkman ]]; then
  export SDKMAN_DIR="${HOME}/.sdkman"
fi
