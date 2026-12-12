# My Dotfiles

## Requirements & Assumptions

Some of these will be installed via the install scripts or `apt` below.

* Root access via `sudo`

### For Ubuntu flavors

```sh
REL="$(lsb_release -cs)"
# LLVM/clang major version.  The Ubuntu archive ships it, so no apt.llvm.org
# repo is needed.  To upgrade, change this number, rerun the apt install below,
# then rerun: LLVM=<n> sh ~/dotfiles/helpers/debianish-update-alternatives.sh
export LLVM=22
sudo -v
sudo apt update
sudo apt install -y curl wget software-properties-common
sudo add-apt-repository -y universe
sudo add-apt-repository -y multiverse
sudo add-apt-repository -y ppa:git-core/ppa
curl -fsSL "http://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key" | \
  sudo gpg --dearmor -o /etc/apt/trusted.gpg.d/nodesource.gpg 
sudo add-apt-repository \
  "deb https://deb.nodesource.com/node_24.x nodistro main"
curl -fsSLo /tmp/debsuryorg-archive-keyring.deb \
  https://packages.sury.org/debsuryorg-archive-keyring.deb
sudo dpkg -i /tmp/debsuryorg-archive-keyring.deb
sudo tee /etc/apt/sources.list.d/php.sources >/dev/null <<EOL
Types: deb
URIs: https://packages.sury.org/php/
Suites: ${REL}
Components: main
Signed-By: /usr/share/keyrings/debsuryorg-archive-keyring.gpg
EOL
sudo apt install -y autoconf automake autossh bison btop build-essential clang-${LLVM} \
  clang-${LLVM}-doc clang-format-${LLVM} clang-tidy-${LLVM} clang-tools-${LLVM} \
  clangd-${LLVM} cmake cpanminus flex fswatch gettext git git-extras golang jq \
  libc++-${LLVM}-dev-wasm32 libc++abi-${LLVM}-dev-wasm32 libclang-${LLVM}-dev \
  libclang-common-${LLVM}-dev libclang-rt-${LLVM}-dev \
  libclang-rt-${LLVM}-dev-wasm32 libclang-rt-${LLVM}-dev-wasm64 \
  libclang1-${LLVM} libcurl4-openssl-dev libevent-dev libfuzzer-${LLVM}-dev \
  libgit2-dev libjansson-dev libllvm-${LLVM}-ocaml-dev libllvm${LLVM} \
  liblua5.3-dev liblzma-dev libncurses-dev libnss3-tools libomp-${LLVM}-dev \
  libsqlite3-dev libssh2-1-dev libssl-dev libtool libxml2-dev libyaml-dev \
  lld-${LLVM} lldb-${LLVM} llvm-${LLVM} llvm-${LLVM}-dev llvm-${LLVM}-doc \
  llvm-${LLVM}-examples llvm-${LLVM}-runtime lsyncd lua5.3 mysql-client \
  ninja-build nodejs php-common php-curl php-gd php-imagick php-mbstring \
  php-memcache php-pear php-xdebug php-xml php-zip php8.6-cli php8.6-dev \
  php8.6-fpm php8.6-mysql php8.6-readline php8.6-soap php8.6-sqlite3 php8.6-xml \
  pkg-config pv python-is-python3 python3-clang-${LLVM} python3-dev python3-venv \
  ruby-dev shellcheck tidy unzip wget xcape xsel zip zlib1g-dev zsh

git clone https://github.com/darcmattr/dotfiles ~/dotfiles
sh ~/dotfiles/helpers/debianish-update-alternatives.sh
chsh -s $(which zsh)
# Append the ZDOTDIR lines only once, so reruns do not duplicate them
if ! grep -qs ZDOTDIR /etc/zsh/zshenv; then
  sudo tee -a /etc/zsh/zshenv <<'EOL'
emulate sh -c 'source /etc/profile'
export ZDOTDIR=${XDG_CONFIG_HOME:-$HOME/.config}/zsh
EOL
fi
```

### Running the install

The install has two phases because `.zshenv` (which sets `PATH`, `GOBIN`,
`PERL5LIB` and friends) is itself installed by the first phase.

```sh
bash ~/dotfiles/bootstrap.sh
```

Restart the shell so `.zshenv` is loaded, then run the second phase:

```sh
zsh ~/dotfiles/init.sh
```

Both scripts are safe to rerun.  `bootstrap.sh` skips links that are already
correct, and moves any conflicting real file (such as a stock `~/.bashrc`) to
`<name>.bak.<epoch>` instead of overwriting it.  `init.sh` skips tools that are
already installed, and rebuilds a git checkout from `~/contrib` only when its
tag changes.  A failing step does not stop the run.  The summary at the end
lists failed steps, and the full output is appended to
`~/.local/state/dotfiles/init.log`.  `init.sh` refuses to start if `.zshenv` was
not loaded, which means the restart was skipped.

### Neovim Perl provider

The Perl provider uses the `perl` executable on `PATH` and the `Neovim::Ext`
CPAN module; it does not need a separate host executable. The Ubuntu
prerequisites above install `cpanminus` and the compiler toolchain. After
`bootstrap.sh`, restart the shell and run `init.sh`; its `cpan` step installs
`Neovim::Ext` into `~/.local/lib/perl5`. `.zshenv` adds that directory to
`PERL5LIB`, and the install step verifies that the selected Perl can load the
module.

To check it manually, run these from the configured shell:

```sh
perl -MNeovim::Ext -e 'print "$Neovim::Ext::VERSION\n"'
nvim -c 'checkhealth vim.provider'
```

Do not set `g:loaded_perl_provider` to `1`; leave it unset to enable detection.
Set `g:perl_host_prog` only when Neovim should use a specific Perl executable.

## Experimental notes

### Kotlin

Experimenting with Kotlin now, it requires a Java compiler and the `sdk` script
to be installed first:

```sh
curl -s https://get.sdkman.io | bash
```

Reload shell session, then:

    sdk install kotlin

Which installs the `kotlinc` compiler and `kotlinc-jvm` REPL utility.

### WSL/Windows stuffs

```
#!/bin/sh
(cd wslu && git up && make DESTDIR="${HOME}" PREFIX="${HOME}/.local" all install)
(cd jq && git up && ./configure --prefix="${LOCAL}" --with-oniguruma=builtin && make install-binaries clean)
(cd raylib && git up ; make PLATFORM=PLATFORM_DESKTOP ; make ROOT=root DESTDIR="${LOCAL}" install clean )
(cd $HOME/contrib/neovim && git up && make CMAKE_BUILD_TYPE=Release CMAKE_INSTALL_PREFIX="${LOCAL}" all install distclean)
(cd $HOME/contrib/vscode-js-debug && git up && npm install --ignore-scripts --legacy-peer-deps && npx gulp dapDebugServer)
(cd $HOME/contrib/vscode-php-debug && git up && npm install --legacy-peer-deps && npm run build)
(cd $HOME/contrib/tmux && git up && ./autogen.sh && ./configure --prefix=$LOCAL --enable-sixel --with-TERM=tmux-256color && make install clean)
```

Create a desktop shortcut, with Properties: Target
```
C:\Windows\System32\wsl.exe -e zsh -lic "nohup wezterm &"
```

#### kitty.cmd
```
@echo off
wsl.exe -d UbuntuCustom --cd ~ --exec zsh -l -c "~/.local/bin/kitty"
```

#### Powershell on Windows

Install Chocolatey and activate winget [TODO]

Install current Powershell v7 through Windows Store

```powershell
winget install JanDeDobbeleer.OhMyPosh -s winget
Get-PoshThemes
Install-Module PSReadline
. $PROFILE
```

Contents of `$env:USERPROFILE\Documents\PowerShell\Microsoft.PowerShell_profile.ps1`, can edit it by `notepad $PROFILE`.

```powershell
oh-my-posh init pwsh --config $env:LOCALAPPDATA\Programs\oh-my-posh\themes\atomicBit.omp.json | Invoke-Expression
Enable-PoshTooltips
if ($host.Name -eq 'ConsoleHost') {
  Import-Module PSReadline 
  Set-PSReadlineOption -EditMode vi -BellStyle None
}
```
Once the profile is set up, run the following commands in a Powershell prompt:

Update by `Update-Module` for PSReadline, and
`winget upgrade JanDeDobbeleer.OhMyPosh`

#### fvim.exe cmd shortcut

Assumes FVim installed through Chocolatey.

Make file named `fvim.cmd`:

```cmd
@echo off
wsl /mnt/c/tools/fvim/fvim.exe --wsl "$(wslpath %1)" &
```

### Self-signed certificates

Once Golang is installed, `mkcert` will also be. Run `mkcert -install`. If
running it in WSL, I found it's best to generate the certificate pairs on the
WSL side, and to copy the generated root file to the Windows-side directory, and
run `mkcert -install` there.

### MySQL safe password storage

The utility `mysql_config_editor` is essential to keeping plaintext passwords
out of local configuration files.

An example

```sh
mysql_config_editor set --login-path=local --host=127.0.0.1 --user=<db_user> --password
```

### Notes for Keyboard Mapping for laptops

I have a keyboard where I can edit the keymaps through its own firmware, so this
following section is only here for historical purposes. I might even delete it
and rely on source history to refer to it. 

Now that I have a fancy keyboard with its own stored keymapping, I no longer
have to work around the mapping dance between escape/control/capslock. But for
when I get a new ThinkPad to toy around with, here we are

#### Under X11

TODO: figure out how to translate this to a libinput config

    ```
    !
    ! This is an `xmodmap' input file for
    !   PC 101 key, thin Delete, tall Enter (XFree86; US) keyboards.
    ! Automatically generated on Thu Jan 17 06:15:49 2013 by darc with
    ! XKeyCaps 2.46; Copyright (c) 1999 Jamie Zawinski <jwz@jwz.org>.
    ! http://www.jwz.org/xkeycaps/
    !
    ! This file presupposes that the keyboard is in the default state, and
    ! may malfunction if it is not.
    !
    remove Lock      = Caps_Lock

    keycode 0x42 =	Control_L	NoSymbol	Control_L

    add    Control = Control_L

    ! for the Thinkpad keyboard
    pointer = 1 9 3 4 5 6 7 8 2 10 11 12
    ```

#### Under Wayland

I tried GNOME-under-Wayland, which means the `.Xmodmap` file does nothing
anymore, so the alternative as I see it is to edit system files to get what
I had before. The `speshul` file has my interventions, there, and I had to copy
it to `/usr/share/X11/xkb/symbols/speshul`, append

    speshul:speshul = +speshul(speshul)

to the

    ! option = symbols

section in the file `/usr/share/X11/xkb/rules/evdev`, and append

    speshul:speshul      Caps -> Ctrl, Ctrl -> Esc, Esc -> Caps

to the end of `/usr/share/X11/xkb/symbols/evdev.lst`, then using `dconf editor`,
I had to add `'speshul:speshul'` to the **Custom value** field array to
`/org/gnome/desktop/input-sources/xkb-options`. (ugh).

#### Configure CAPSLOCK

Manually install https://github.com/ililim/dual-key-remap in order to get the
same "tap CAPSLOCK for Escape, press for Control" behavior that exists in the
Unix-like configuration. Use [Winaero Tweaker](https://winaerotweaker.com) to
make an "Elevated Shortcut" for the program and place it in the Startup folder
so the remapping can work in Admin mode shells. 

In Unix-like environments `xcape` provides that functionality.
