# dotfiles

Ubuntu only (tested on 24.04). Run as your user — sudo is used for APT:

```sh
git clone https://github.com/nosurfer/dotfiles
cd dotfiles && ./configure.sh
```

## Installs

- APT: zsh, gdb, kitty, neovim, tmux, git, eza, aria2, clangd, cargo, npm, ruby, stow + build deps
- [Pwndbg](https://pwndbg.re) — official portable build, run with `pwndbg`
- [pwninit](https://github.com/io12/pwninit) — cargo, `~/.local/bin/pwninit`
- [one_gadget](https://github.com/david942j/one_gadget) — gem, `~/.local/bin/one_gadget`
- [powerlevel10k](https://github.com/romkatv/powerlevel10k)

## Configures

- zsh, kitty, tmux, nvim — stow symlinks (nvim lockfile is not linked)
- Zsh as default login shell — relogin to apply
- `~/.gdbinit` for plain gdb; use `pwndbg` for Pwndbg

Re-running `./configure.sh` is safe: everything already present is skipped.
