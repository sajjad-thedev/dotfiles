# Omarchy 4.6 Setup Notes

> Historical reference for the manual setup steps this repository automates.
> The current implementation lives in `bootstrap.sh`; see `README.md` for usage.

**Author:** Sajjad Ahmed (`sajjad-thedev`)
**Target OS:** Omarchy 4.6 (Arch Linux, Hyprland, Foot)
**Dotfiles Method:** GNU Stow packages mirroring `$HOME` paths, except `keyd/`,
which is copied to `/etc/keyd/default.conf` with `sudo`.

## System baseline

- **OS:** Omarchy 4.6 (Arch Linux-based)
- **Compositor:** Hyprland (Omarchy defaults plus modular overrides in `hypr/.config/hypr`)
- **Terminal:** Foot (theme from Omarchy; blur and transparency configured)
- **Shell:** Zsh with Antidote and single-line Pure prompt
- **Multiplexer:** tmux at `~/.config/tmux/tmux.conf` with TPM in `~/.tmux/plugins`
- **Editor:** Neovim (LazyVim base, Catppuccin Mocha)
- **Remapping:** `keyd` (`/etc/keyd/default.conf`)

## 1. Battery / TLP

- Remove `omarchy-power-profiles-daemon`.
- Install and enable `tlp` + `tlp-pd`.
- Symlink `/usr/bin/tlpctl` -> `/usr/local/bin/powerprofilesctl`.

## 2. Git and SSH

- Global Git config (overridable via `GIT_NAME` / `GIT_EMAIL` when running
  `bootstrap.sh`):
  - `user.name="sajjad-thedev"`
  - `user.email="sajjad.thedev@gmail.com"`
  - `init.defaultBranch=main`
  - `pull.rebase=false`
  - `push.autoSetupRemote=true`
- Generate `~/.ssh/id_ed25519`, start `ssh-agent`, and add the public key to
  GitHub. `bootstrap.sh` copies the public key with `wl-copy` when a Wayland
  session is active, then leaves GitHub setup and `ssh-add` as manual steps.

## 3. Dotfiles repository

Clone the repository to `~/dotfiles`:

```bash
git clone https://github.com/sajjad-thedev/dotfiles.git ~/dotfiles
```

Then preview and run the bootstrap:

```bash
cd ~/dotfiles
./bootstrap.sh --dry-run
./bootstrap.sh
```

Static configurations are stowed with `stow --restow`; existing conflicting
paths are backed up under `~/.dotfiles_backup_<timestamp>*`.

## 4. Zsh and prompt

- Install `zsh`, set it as the default shell.
- Clone Antidote to `~/.antidote`.
- Stow `zsh/.zshrc` and `zsh/.zsh_plugins.txt`.
- Antidote builds `~/.zsh_plugins.zsh` on first run or when the plugin list
  changes. Heavy plugins use `kind:defer` to keep startup fast.

## 5. tmux

- Clone TPM to `~/.tmux/plugins/tpm`.
- Stow `~/.config/tmux/tmux.conf` and its `conf.d/` modules.
- Stow `~/.local/bin/tmux-sessionizer` (ensure it is executable); a
  `tmux-sessionizer.sh` compatibility symlink is created too.
- Install tmux plugins via TPM (`install_plugins`).

## 6. keyd

- Install `keyd`.
- Copy `keyd/default.conf` to `/etc/keyd/default.conf` (Caps Lock = Esc tap /
  Ctrl hold, Esc = Caps Lock), backing up any existing file.
- Enable and start the `keyd` service.

## 7. Neovim (LazyVim) and toolchain

- Install system/Mason dependencies, including:

  ```bash
  sudo pacman -S --needed nodejs npm base-devel git unzip tar gzip curl wget clang cmake ninja gdb python python-pip ruff ripgrep fd fzf jq
  ```

- Stow the tracked Neovim config (`nvim/.config/nvim`).
- Runtime plugin data stays in `~/.local/share/nvim` and `~/.cache/nvim`.
- `bootstrap.sh` runs `nvim --headless "+Lazy! sync" +qa` as an optional check.

## 8. Languages, dev tools, and core packages

- CLI & C/C++/Python/Web toolchain:

  ```bash
  sudo pacman -S --needed base-devel git github-cli lazygit clang gcc cmake ninja gdb valgrind python python-pip ruff sqlite ripgrep fd fzf jq bat eza zoxide btop unzip tar gzip curl wget mpv wl-clipboard
  ```

- Java setup:

  ```bash
  sudo pacman -S --needed jdk21-openjdk jdk25-openjdk maven gradle
  sudo archlinux-java set java-25-openjdk
  ```

## Manual post-install checklist

- Start `ssh-agent`, add `~/.ssh/id_ed25519` with `ssh-add`, then add its
  public key to GitHub.
- Run `gh auth login`.
- Run `hyprctl reload` inside the Omarchy session.
- Verify Git identity with `git config --global user.name` and
  `git config --global user.email`.
