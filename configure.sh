#!/usr/bin/env bash
set -euo pipefail

fail() {
  printf '%s\n' "$*" >&2
  exit 1
}

[[ -r /etc/os-release ]] || fail 'Cannot identify this distribution.'
source /etc/os-release
[[ ${ID:-} == ubuntu ]] || fail 'This installer supports Ubuntu only.'
(( EUID != 0 )) || fail 'Run this as your regular user; the installer uses sudo for APT.'

repo_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)

find_gdbinit() {
  local file="${XDG_CONFIG_HOME:-$HOME/.config}/gdb/gdbinit"
  if [[ -e $file || -L $file ]]; then
    printf '%s\n' "$file"
  else
    printf '%s\n' "$HOME/.gdbinit"
  fi
}

configure_gdb() {
  local init=$1
  if [[ ! -e $init && ! -L $init ]]; then
    (set -o noclobber; printf '%s\n' 'set debuginfod enabled on' 'set debug-file-directory ./debug' > "$init")
  fi
}

install_portable_pwndbg() (
  if [[ -x $HOME/.local/bin/pwndbg ]] || command -v pwndbg >/dev/null 2>&1; then
    return
  fi
  local path scratch
  for path in "$HOME/.local/lib/pwndbg-gdb" "$HOME/.local/bin/pwndbg"; do
    [[ ! -e $path && ! -L $path ]] || fail "Not replacing an existing Pwndbg path: $path"
  done
  scratch=$(mktemp -d)
  trap 'rm -f -- "$scratch/install.sh"; rmdir -- "$scratch"' EXIT
  curl --proto '=https' --tlsv1.2 -LsSf 'https://install.pwndbg.re' -o "$scratch/install.sh"
  sh "$scratch/install.sh" -u -t pwndbg-gdb
  [[ -x $HOME/.local/bin/pwndbg ]] || fail 'The Pwndbg installer did not create its launcher.'
)

install_pwninit() {
  if [[ ! -x $HOME/.cargo/bin/pwninit ]]; then
    if ! cargo install --locked pwninit@3.3.3; then
      printf '%s\n' 'APT Cargo is too old for this pwninit release; installing Rust via rustup.' >&2
      scratch=$(mktemp -d)
      curl --proto '=https' --tlsv1.2 -LsSf https://sh.rustup.rs -o "$scratch/rustup-init.sh"
      sh "$scratch/rustup-init.sh" -y --profile minimal --default-toolchain stable --no-modify-path
      rm -f -- "$scratch/rustup-init.sh"
      rmdir -- "$scratch"
      source "$HOME/.cargo/env"
      cargo install --locked pwninit@3.3.3
    fi
  fi
  if [[ ! -e $HOME/.local/bin/pwninit && ! -L $HOME/.local/bin/pwninit ]]; then
    mkdir -p -- "$HOME/.local/bin"
    ln -s -- "$HOME/.cargo/bin/pwninit" "$HOME/.local/bin/pwninit"
  fi
  [[ -x $HOME/.local/bin/pwninit ]] || fail 'pwninit was not installed correctly.'
}

install_one_gadget() {
  if [[ ! -x $HOME/.local/bin/one_gadget ]]; then
    mkdir -p -- "$HOME/.local/bin"
    gem install --user-install --no-document --bindir "$HOME/.local/bin" one_gadget
  fi
  [[ -x $HOME/.local/bin/one_gadget ]] || fail 'one_gadget was not installed correctly.'
}

packages=(
  aria2 build-essential ca-certificates cargo clangd curl eza gdb git kitty liblzma-dev
  libssl-dev neovim npm pkg-config python3-dev python3-venv ruby ruby-rubygems stow tmux
  xz-utils zsh
)
sudo apt-get update
sudo apt-get install -y "${packages[@]}"
install_portable_pwndbg
install_pwninit
install_one_gadget
configure_gdb "$(find_gdbinit)"

if [[ ! -e $HOME/powerlevel10k && ! -L $HOME/powerlevel10k ]]; then
  git clone --quiet --depth 1 --branch v1.20.0 https://github.com/romkatv/powerlevel10k.git "$HOME/powerlevel10k"
fi

stow --no-folding --ignore='(^|/)lazy-lock\.json$' --dir="$repo_dir" --target="$HOME" zsh kitty tmux nvim

account=$(id -un)
passwd_entry=$(getent passwd "$account")
zsh_shell=/usr/bin/zsh
if [[ ! -x $zsh_shell ]] || ! grep -Fxq -- "$zsh_shell" /etc/shells; then
  fail "Zsh is not registered as a login shell: $zsh_shell"
fi
if [[ ! ${passwd_entry##*:} -ef $zsh_shell ]]; then
  sudo chsh -s "$zsh_shell" "$account"
  printf '%s\n' 'Zsh is now your default login shell. It takes effect at your next login.'
fi

printf '%s\n' 'Ubuntu packages and dotfiles configured. Run pwndbg for Pwndbg or gdb for plain system GDB.'
