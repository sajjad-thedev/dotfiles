# Omarchy 4.6 Bootstrap Setup Log

> Goal: Feed this file + `DOTFILES_MANIFEST.md` to Copilot CLI to generate a single automated bootstrap script for fresh Omarchy installs.

**Author:** Sajjad Ahmed (`sajjad-thedev`)
**Target OS:** Omarchy 4.6 (Arch Linux, Hyprland, Foot)
**Dotfiles Method:** GNU Stow (single-unit packages mirroring `$HOME` paths) excluding keyd which is copied to its destination via `sudo`

---

## 0. System & Hardware Baseline

- **OS:** Omarchy 4.6 (Arch Linux-based)
- **Compositor:** Hyprland
- **Terminal:** Foot (with blur and transparency)
- **Shell:** Zsh (Antidote) + Starship prompt
- **Multiplexer:** tmux (with TPM plugin manager)
- **Editor:** Neovim (`omarchy-nvim` / LazyVim base, Catppuccin Mocha)
- **Remapping:** `keyd` (`/etc/keyd/default.conf`)

## 1. Battery / TLP

- Remove `omarchy-power-profiles-daemon`.
- Install and enable `tlp` + `tlp-pd`.
- Symlink `/usr/bin/tlpctl` -> `/usr/local/bin/powerprofilesctl`.

## 3. Git & SSH

- Global Git config:
  - `user.name="sajjad-thedev"`
  - `user.email="sajjad.thedev@gmail.com"`
  - `init.defaultBranch=main`
  - `pull.rebase=false`
  - `push.autoSetupRemote=true`
- Generate `~/.ssh/id_ed25519`, start `ssh-agent`, copy public key with `wl-copy` then wait for the user until they create SSH key in their github account.

## 4. Dotfiles repo clone

clone my own dotfiles repo `https://github.com/sajjad-thedev/dotfiles.git` to ~/dotfiles for later restoration of configs and stow packages.

## 4. Zsh & Prompt

- Install `zsh` and `starship`, set `zsh` as default shell.
- Clone Antidote (`~/.antidote`), restore configs.

## 5. tmux

- Clone TPM (`~/.tmux/plugins/tpm`).
- Restore `~/.config/tmux/tmux.conf` from dotfiles and `~/.local/bin/tmux-sessionizer` (ensure executable).
- Install tmux plugins via TPM.

## 6. keyd

- Install `keyd`.
- Copy `keyd/default.conf` -> `/etc/keyd/default.conf` (Caps Lock = Esc tap / Ctrl hold, Esc = Caps Lock).
- Enable and start `keyd` service.

## 7. Neovim (LazyVim) + Toolchain

- Install system/Mason dependencies:
  ```bash
  sudo pacman -S --needed nodejs npm base-devel git unzip tar gzip curl wget clang cmake ninja gdb python python-pip ruff ripgrep fd fzf jq
  ```
- Restore tracked Neovim dotfiles (dotfiles/nvim).

## 8. Languages, Dev Tools & Core Packages

- CLI & C/C++/Python/Web toolchain:
  ```bash
  sudo pacman -S --needed base-devel git github-cli lazygit clang gcc cmake ninja gdb valgrind python python-pip ruff sqlite ripgrep fd fzf jq bat eza zoxide btop unzip tar gzip curl wget mpv wl-clipboard
  ```

## 9. Java Setup

- Install Openjdk 21 and Openjdk 25 and set openjdk 25 as default
  ```bash
  sudo pacman -S --needed jdk21-openjdk jdk25-openjdk maven gradle
  sudo archlinux-java set java-25-openjdk
  ```

## 5. Instructions for Generating bootstrap.sh

When generating ~/dotfiles/bootstrap.sh, enforce these requirements:

- Strict & Safe: Start with set -euo pipefail. Never run destructive rm -rf without backing up conflicting existing configs to ~/.dotfiles_backup_<timestamp>/.

- Idempotent: Safe to run multiple times on the same machine (pacman -S --needed, check directory existence before cloning TPM, use stow --restow).

# Clear Execution Order:

- Verify Arch/Omarchy environment and sudo access.

- Install pacman packages and set java-25-openjdk.

- Back up any non-symlinked conflicting files in ~/.config/{nvim,hypr,foot,starship.toml, tmux}, ~/.zshrc.

- Run stow --restow -t "$HOME" nvim hypr foot starship tmux zsh from ~/dotfiles.

- Copy ~/dotfiles/keyd/default.conf to /etc/keyd/default.conf and restart keyd.

- Install TPM and run install_plugins.

- Then run other setups remaining that are already described above (battery, git, ssh, neovim toolchain, languages, dev tools).

- Print a concise summary and next manual steps (e.g., gh auth login, SSH key setup, hyprctl reload).
