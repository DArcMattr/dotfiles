#!/usr/bin/env zsh
# Install helpers sourced by init.sh (and usable from an interactive shell).
#
# Conventions:
# - Every function is safe to rerun: it skips work that is already done.
# - A function returns non-zero when something failed, so init.sh's step()
#   can report it.  Functions never `exit`, because they are sourced.
# - No shell options are set here (set -u etc.) because this file may be
#   sourced into an interactive shell.  init.sh sets them for itself.
# - Paths come from .zshenv (LOCAL, GOBIN, XDG_CONFIG_HOME, ...), which is
#   loaded after the restart that follows bootstrap.sh.
: "${LOCAL:=${HOME}/.local}"

# write_out DEST CMD...: run CMD and write its stdout to DEST only if CMD
# succeeds.  A plain `CMD > DEST` truncates DEST before CMD runs, so a missing
# or failing tool would leave an empty completion file behind.
write_out() {
  local dest=$1; shift
  local tmp
  tmp="$(mktemp)" || return 1
  if "$@" >| "${tmp}"; then
    mkdir -p "${dest:h}"
    mv -- "${tmp}" "${dest}"
  else
    rm -f -- "${tmp}"   # only our own temp file
    return 1
  fi
}

# prune_go_versions GO_BIN KEEP...: delete golang.org/dl wrappers (go1.X.Y) in
# GO_BIN, and their downloaded SDKs in ~/sdk, except the KEEP versions.
# Destructive, but everything removed can be restored with `go1.X.Y download`.
prune_go_versions() {
  local go_bin=$1; shift
  local -a keep=("$@")
  local wrapper ver

  for wrapper in "${go_bin}"/go[0-9]*(N); do
    ver="${wrapper:t}"
    # Only exact go1.X or go1.X.Y names; never touch anything else in GO_BIN.
    [[ "${ver}" =~ '^go[0-9]+\.[0-9]+(\.[0-9]+)?$' ]] || continue
    # (Ie) subscript flag: index of an exact match, 0 when ver is not in keep
    (( ${keep[(Ie)${ver}]} )) && continue

    echo "pruning ${ver}"
    # gup remove also stops gup from tracking it; fall back to a plain delete
    gup remove --force "${ver}" || rm -f -- "${wrapper}"
    rm -rf -- "${HOME}/sdk/${ver}"   # ver is regex-checked above, never empty
  done
}

# grab_go [-u]
#   Install and update the Go tools listed below, then run `gup update`.
#   -u also installs the newest Go release as a user-local toolchain, makes it
#   the default `go`, and prunes older toolchains, keeping the new release and
#   the one that was active before.  (gup cannot do this itself: it only
#   refreshes the golang.org/dl wrapper commands, and each wrapper is pinned to
#   one Go version, so a wrapper is always "up to date".)
# chicken & egg time here, relies on system version of go to bootstrap
#
# glab credential storage (headless WSL, no GUI keyring):
#   glab stores its token through the D-Bus Secret Service.  Without a provider
#   it warns "operating system keyring is unavailable" and writes the token in
#   plaintext to ~/.config/glab-cli/config.yml.  Provider: pass-secret-service
#   (installed by grab_pips), backed by `pass` and a GPG key.  One-time manual
#   setup, because the key needs a passphrase typed at a real terminal (a `!`
#   command in Claude Code has no tty):
#     1. sudo apt install pass gnupg pinentry-curses libgirepository-2.0-dev
#        (the last one lets uv build pygobject for pass-secret-service)
#     2. export GPG_TTY=$(tty)
#        gpg --quick-generate-key "darc-glab-keyring" default default never
#     3. pass init <key fingerprint>      # gpg --list-secret-keys shows it
#     4. ~/.config/systemd/user/pass-secret-service.service:
#          [Service]  Type=dbus  BusName=org.freedesktop.secrets
#                     ExecStart=%h/.local/bin/pass_secret_service
#     5. ~/.local/share/dbus-1/services/org.freedesktop.secrets.service:
#          [D-BUS Service]  Name=org.freedesktop.secrets
#                           SystemdService=pass-secret-service.service
#                           Exec=/bin/false
#        then: systemctl --user daemon-reload
#     6. glab auth login --hostname gitlab.com
#   Check: `pass ls` lists a glab entry and config.yml holds no token.
#   The service has no tty, so it cannot prompt: reads fail with "'NoneType'
#   object has no attribute 'encode'" until gpg-agent holds the passphrase.
#   Prime it from a real terminal before using glab:
#     export GPG_TTY=$(tty); echo | gpg --sign -u <key fingerprint> >/dev/null
#   After the cache expires, prime it again.  default-cache-ttl and
#   max-cache-ttl in ~/.gnupg/gpg-agent.conf set how long that lasts.
#
grab_go() {
  local new_version go_bin pkg bin_name opt
  local upgrade=0
  local -a failed
  local OPTIND=1

  # Newest stable release first.  (include=all would list rc builds too.)
  new_version="$(curl -fsSL 'https://go.dev/dl/?mode=json' | jq -r '.[0].version')"
  # .zshenv exports GOBIN; fall back to GOPATH/bin if it is somehow unset.
  go_bin="$(go env GOBIN)"
  [[ -n ${go_bin} ]] || go_bin="$(go env GOPATH)/bin"

  printf "Remote Go: %s | Local: %s\n\n" "${new_version}" "$(go version | awk '{print $3}')"

  local pkgs=(
    'filippo.io/mkcert'
    'github.com/abenz1267/gomvp'
    'github.com/abice/go-enum'
    'github.com/air-verse/air'
    'github.com/antonmedv/fx'
    'github.com/cweill/gotests/...'
    'github.com/davidrjenni/reftools/cmd/fillstruct'
    'github.com/davidrjenni/reftools/cmd/fillswitch'
    'github.com/docker/docker-language-server/cmd/docker-language-server'
    'github.com/fatih/gomodifytags'
    'github.com/go-delve/delve/cmd/dlv'
    'github.com/golangci/golangci-lint/v2/cmd/golangci-lint'
    'github.com/josharian/impl'
    'github.com/junegunn/fzf'
    'github.com/koron/iferr'
    'github.com/kyoh86/richgo'
    'github.com/netmute/ctags-lsp'
    'github.com/onsi/ginkgo/v2/ginkgo'
    'github.com/segmentio/golines'
    'github.com/sqls-server/sqls'
    'github.com/tdewolff/minify/v2/cmd/minify' # the /v2/ module path is required
    'github.com/tmc/json-to-struct'
    'go.uber.org/mock/mockgen'
    'golang.org/x/tools/cmd/callgraph'
    'golang.org/x/tools/cmd/goimports'
    'golang.org/x/tools/cmd/gonew'
    'golang.org/x/tools/cmd/gorename'
    'golang.org/x/tools/gopls'
    'golang.org/x/vuln/cmd/govulncheck'
    'gotest.tools/gotestsum'
    'mvdan.cc/gofumpt'
  )

  while getopts "u" opt; do
    case "${opt}" in
      u) upgrade=1
        ;;

      *) echo "Invalid Option: -${opt}" >&2
        return 1
        ;;
    esac
  done

  # -u: install the newest Go as a user-local toolchain and make it the default
  if (( upgrade )); then
    [[ -n ${new_version} ]] || { echo "Could not read latest Go version" >&2; return 1; }
    # the wrapper that is active now, read before the link is switched
    local previous="$(basename "$(readlink -f "${LOCAL}/bin/go" 2>/dev/null)")"
    go install "golang.org/dl/${new_version}@latest" || return 1
    "${go_bin}/${new_version}" download || return 1
    ln -sf "${go_bin}/${new_version}" "${LOCAL}/bin/go"
    # Prune only after the new toolchain downloaded and became the default.
    prune_go_versions "${go_bin}" "${new_version}" "${previous}"
  fi

  if ! command -v gup >/dev/null 2>&1; then
    go install github.com/nao1215/gup@latest || failed+=("gup")
  fi

  for pkg in "${pkgs[@]}"; do
    bin_name="${pkg##*/}"
    # A trailing /... installs several tools; use the parent directory's name
    [[ "${bin_name}" = "..." ]] && bin_name="$(basename "$(dirname "${pkg}")")"
    if [[ ! -f "${go_bin}/${bin_name}" ]]; then
      # keep going on failure so one bad module does not block the rest
      go install "${pkg}@latest" || failed+=("${pkg}")
    fi
  done

  # glab reads its version from the main.version linker variable, not from the
  # Go module version.  A plain `go install` leaves it at "DEV", which prints
  # "glab DEV ()" and triggers "skipping unparseable buildInfo.Version" on every
  # run.  So build it with the newest tag stamped in, and skip the build when
  # the installed glab already reports that version.
  local glab_mod=gitlab.com/gitlab-org/cli glab_ver
  # newest tagged release, e.g. v1.133.0 (same form the upstream release build uses)
  glab_ver="$(go list -m -f '{{.Version}}' "${glab_mod}@latest")"
  if [[ -z ${glab_ver} ]]; then
    failed+=("glab")
  # `glab --version` prints "glab 1.133.0 (...)"; match without the leading v
  elif [[ -x "${go_bin}/glab" && "$("${go_bin}/glab" --version 2>/dev/null)" == *"${glab_ver#v}"* ]]; then
    echo "glab ${glab_ver} already installed"
  else
    go install -ldflags "-X main.version=${glab_ver}" "${glab_mod}/cmd/glab@${glab_ver}" || failed+=("glab")
  fi

  # glab is excluded: gup rebuilds with a plain `go install`, which would drop
  # the version stamp set above.
  gup update --exclude glab || failed+=("gup update")

  if (( ${#failed} )); then
    echo "grab_go failed: ${failed[*]}" >&2
    return 1
  fi
}

# Global npm tools via pnpm.  PNPM_HOME and its bin directory come from
# .zshenv, so `pnpm setup` (which edits the symlinked rc file) is not needed.
grab_pnpm() {
  local -a pkgs=(
    "@agentclientprotocol/claude-agent-acp"
    "@stylelint/language-server"
    "bash-language-server"
    "intelephense"
    "quicktype"
    "sass"
    "stylelint"
    "svgo"
    "typescript"
    "typescript-language-server"
    "vscode-langservers-extracted"
  )

  sudo corepack enable || return 1                    # idempotent
  corepack prepare pnpm@latest --activate || return 1
  mkdir -p "${PNPM_HOME}/bin"
  write_out "${LOCAL}/share/zsh/site-functions/_pnpm" pnpm completion zsh
  (cd "${HOME}" && pnpm install -g "${pkgs[@]}")
}

grab_rust() {
  # ~/.cargo/config:
  #     [net]
  #     git-fetch-with-cli=true
  # bootstrap rust's cargo packages for local user account
  local cargo_path="${HOME}/.cargo/bin"
  local pkg
  local -a failed
  # Prefer prebuilt binaries via cargo-binstall; it falls back to compiling.
  local -a pkgs=(
    bat
    cargo-update
    diffsitter
    difftastic
    fd-find
    lsd
    neovide
    phpantom_lsp
    starship
    tree-sitter-cli
    typst-cli
    uv
  )
  // cargo install --locked --git https://github.com/pamburus/hl.git
  // cargo install cargo-update --force --features vendored-openssl,vendored-libgit2,vendored-libcurl
  mkdir -p "${cargo_path}" "${LOCAL}/share/zsh/site-functions" "${LOCAL}/share/man/man1"
  if [[ ! -x "${cargo_path}/rustup" ]]; then
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path || return 1
  fi
  # Make cargo visible for this run even if .zshenv predates the install.
  path=("${cargo_path}" $path)

  [[ -x "${cargo_path}/cargo-binstall" ]] || cargo install cargo-binstall || return 1

  # cargo install --list | awk '/^[[:alnum:]]/ {print $1}'
  # lsd will install shell completions if SHELL_COMPLETIONS_DIR is set in the environment before
  # building with cargo
  for pkg in "${pkgs[@]}"; do
    cargo binstall --no-confirm "${pkg}" || failed+=("${pkg}")
  done
  cargo install cargo-update  --features vendored-openssl,vendored-libgit2,vendored-libcurl
  # ripgrep needs the pcre2 feature, which only a source build provides
  cargo install ripgrep --features pcre2 || failed+=("ripgrep")
  cargo install-update -a -g || failed+=("cargo install-update")

  local sf="${LOCAL}/share/zsh/site-functions"
  write_out "${sf}/_rustup"     "${cargo_path}/rustup" completions zsh || failed+=("rustup completion")
  write_out "${sf}/_bat"        "${cargo_path}/bat" --completion zsh || failed+=("bat completion")
  write_out "${sf}/_diffsitter" "${cargo_path}/diffsitter" gen-completion zsh || failed+=("diffsitter completion")
  write_out "${sf}/_fd"         "${cargo_path}/fd" --gen-completions zsh || failed+=("fd completion")
  write_out "${LOCAL}/share/man/man1/rg.1" "${cargo_path}/rg" --generate man || failed+=("rg man page")
  write_out "${sf}/_rg"         "${cargo_path}/rg" --generate complete-zsh || failed+=("rg completion")
  write_out "${sf}/_starship"   "${cargo_path}/starship" completions zsh || failed+=("starship completion")
  write_out "${sf}/_tree-sitter" "${cargo_path}/tree-sitter" complete --shell zsh || failed+=("tree-sitter completion")
  write_out "${sf}/_uv"         "${cargo_path}/uv" generate-shell-completion zsh || failed+=("uv completion")

  if (( ${#failed} )); then
    echo "grab_rust failed: ${failed[*]}" >&2
    return 1
  fi
}

grab_pips() { # install after rust install, which installs uv
  # Ubuntu 26.04 defaults to Python 3.14; several of these older packages may
  # not build there, so pin the interpreter uv uses for the tool environments.
  local py=3.12
  local spec name installed
  local -a failed

  # pynvim is not listed: it ships no executables, so `uv tool install` fails.
  # neovim-remote pulls it in as a dependency.
  local tools=(
    'docutils'
    'doge'
    'flake8'
    'gsutil'
    'httpie'
    'icdiff'
    'marimo[recommended]'
    'mercurial'
    'mycli[all]'
    # PyPI 0.1a0 imports cryptography.utils.int_from_bytes, removed upstream; git master works
    'pass-secret-service@git+https://github.com/mdellweg/pass_secret_service.git'
    'neovim-remote'
    'pip'
    'powerline-status@git+https://github.com/powerline/powerline.git@2.8.4'
    'pyemojify'
    'python-lsp-server[yapf]'
    's3cmd'
    'semgrep'
    'sphinx'
  )

  installed="$(uv tool list)"
  for spec in "${tools[@]}"; do
    # strip extras ([...]) and a pinned source (@...) to get the package name
    name="${${spec%%@*}%%\[*}"
    if ! print -r -- "${installed}" | grep -q "^${name} "; then
      uv tool install --python "${py}" "${spec}" || failed+=("${spec}")
    fi
  done
  uv tool upgrade --all || failed+=("uv tool upgrade")

  if (( ${#failed} )); then
    echo "grab_pips failed: ${failed[*]}" >&2
    return 1
  fi
}

grab_composer() {
  if (( ! $+commands[composer] )); then
    local tmp
    tmp="$(mktemp -d)" || return 1
    (
      cd "${tmp}" || exit 1
      local expected actual
      expected="$(curl -fsSL https://composer.github.io/installer.sig)" || exit 1
      curl -fsSLo composer-setup.php https://getcomposer.org/installer || exit 1
      actual="$(php -r "echo hash_file('sha384', 'composer-setup.php');")"

      # Never run an installer whose checksum does not match the published one.
      if [[ "${expected}" != "${actual}" ]]; then
        echo 'ERROR: Invalid installer signature' >&2
        exit 1
      fi

      php composer-setup.php --quiet --install-dir="${LOCAL}/bin" --filename=composer
    )
    local rc=$?
    rm -rf -- "${tmp}"   # our own mktemp directory only
    (( rc == 0 )) || return "${rc}"
    composer global install
  else
    composer self-update
    composer global upgrade
  fi
}

grab_gems() {
  local gem_name
  local -a failed
  if (( $+commands[ruby] && $+commands[gem] )); then
    for gem_name in lolcat neovim mailcatcher solargraph; do
      # `gem list -i` exits 0 when the gem is already installed
      gem list -i "${gem_name}" >/dev/null || \
        gem install --user-install "${gem_name}" || failed+=("${gem_name}")
    done
  fi
  if (( ${#failed} )); then
    echo "grab_gems failed: ${failed[*]}" >&2
    return 1
  fi
}

# grab_git -d DIR -r REPO [-b REF] [-c BUILD_CMD]
#   Clone or update REPO in DIR and check out REF, or the newest tag reachable
#   from the remote's default branch (origin/HEAD) when -b is not given.
#   BUILD_CMD (optional) runs in DIR through eval.  It is skipped when the
#   same ref was already built, tracked by a stamp file under XDG state.
grab_git() {
  local dir repo branch build opt ref stamp
  local OPTIND=1
  while getopts ":r:d:b:c:" opt; do
    case "${opt}" in
      d) dir="${OPTARG}" ;;
      r) repo="${OPTARG}" ;;
      b) branch="${OPTARG}" ;;
      c) build="${OPTARG}" ;;
      :) echo "Option -${OPTARG} requires an argument." >&2; return 1 ;;
      *) echo "Invalid Option: -${OPTARG}" >&2; return 1 ;;
    esac
  done
  [[ -n ${dir} && -n ${repo} ]] || { echo "grab_git: -d and -r are required" >&2; return 1; }

  if [[ -d "${dir}/.git" ]]; then
    git -C "${dir}" remote update -p origin || return 1
  else
    git clone "${repo}" "${dir}" || return 1
  fi
  # origin/HEAD records the remote's default branch (main, master, ...), so
  # nothing here hardcodes a branch name.
  git -C "${dir}" remote set-head origin --auto >/dev/null
  ref="${branch:-$(git -C "${dir}" describe --abbrev=0 --tags origin/HEAD)}"
  [[ -n ${ref} ]] || { echo "grab_git: no tag found in ${dir}" >&2; return 1; }
  git -C "${dir}" checkout -q "${ref}" || return 1

  [[ -n ${build} ]] || return 0
  stamp="${XDG_STATE_HOME:-${HOME}/.local/state}/dotfiles/${dir:t}.built"
  if [[ -f ${stamp} && "$(<"${stamp}")" == "${ref}" ]]; then
    echo "${dir:t} ${ref} already built"
    return 0
  fi
  mkdir -p "${stamp:h}"
  (cd "${dir}" && eval "${build}") && print -r -- "${ref}" >| "${stamp}"
}

# Prezto, with autoenv added as a plain clone.  (`git submodule add` would
# edit prezto's own .gitmodules and fail on every rerun.)
grab_prezto() {
  local dest="${ZDOTDIR:-${HOME}}/.zprezto"
  if [[ ! -d "${dest}/.git" ]]; then
    git clone --recursive https://github.com/sorin-ionescu/prezto.git "${dest}" || return 1
  fi
  if [[ ! -d "${dest}/contrib/autoenv/.git" ]]; then
    git clone https://github.com/zpm-zsh/autoenv.git "${dest}/contrib/autoenv" || return 1
  fi
}

# wp-cli, verified against the published SHA-512 before it is installed, plus
# the psysh package.
grab_wpcli() {
  local base=https://raw.githubusercontent.com/wp-cli/builds/gh-pages/phar
  local tmp rc
  if (( ! $+commands[wp] )); then
    tmp="$(mktemp -d)" || return 1
    (
      cd "${tmp}" || exit 1
      curl -fsSLO "${base}/wp-cli.phar" || exit 1
      curl -fsSLO "${base}/wp-cli.phar.sha512" || exit 1
      # the .sha512 file holds only the hash, so supply the file name
      print -r -- "$(<wp-cli.phar.sha512)  wp-cli.phar" | sha512sum -c - || exit 1
      install -m 0755 wp-cli.phar "${LOCAL}/bin/wp"
    )
    rc=$?
    rm -rf -- "${tmp}"   # our own mktemp directory only
    (( rc == 0 )) || return "${rc}"
  fi
  if [[ ! -d "$(wp package path)/vendor/schlessera/wp-cli-psysh" ]]; then
    wp package install https://github.com/schlessera/wp-cli-psysh.git
  fi
}

# cpanm installs into ${LOCAL} (lib/perl5, bin).  Use the Perl selected from
# PATH for both installation and verification; cpanminus itself comes from apt.
grab_cpan() {
  local perl_prog="${commands[perl]:-}"
  local cpanm_prog="${commands[cpanm]:-}"

  [[ -n "${perl_prog}" ]] || { echo "perl not found in PATH" >&2; return 1; }
  [[ -n "${cpanm_prog}" ]] || { echo "cpanm not found; install the cpanminus package" >&2; return 1; }

  "${perl_prog}" "${cpanm_prog}" -l "${LOCAL}" -n local::lib Neovim::Ext PLS || return 1
  "${perl_prog}" -MNeovim::Ext -e 'print "$Neovim::Ext::VERSION\n"' || {
    echo "Neovim::Ext failed to load with ${perl_prog}; check PERL5LIB and rebuild its XS dependencies." >&2
    return 1
  }
}
