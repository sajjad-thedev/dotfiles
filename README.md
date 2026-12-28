# Dotfiles

Personal **Arch Linux + Omarchy** setup, managed mostly with GNU Stow. `bootstrap.sh` helps reproduce it on a fresh install; it is designed for Omarchy 4.6, not a universal Omarchy installer.

## Fresh install

From a terminal in your Omarchy session, clone the repo and preview the changes:

```bash
git clone https://github.com/sajjad-thedev/dotfiles.git ~/dotfiles
cd ~/dotfiles
./bootstrap.sh --dry-run
```

Read the preview, then run the setup as your regular user (not with `sudo`):

```bash
./bootstrap.sh
```

It may ask for your sudo password, pacman confirmation, or an SSH key passphrase. Keep the terminal open while it runs.

## What the script sets up

- Checks for Arch Linux, Omarchy, and the expected Stow package directories.
- Installs missing packages with `pacman -S --needed`: developer/build tools, CLI utilities, Neovim toolchain dependencies, Zsh, Starship, tmux, keyd, TLP, and Java 21/25 with Maven and Gradle.
- Sets Java 25 as the default and Zsh as your login shell. If installed, removes `omarchy-power-profiles-daemon`, enables TLP, and configures the `powerprofilesctl` compatibility symlink.
- Stows the repository's Neovim, Hyprland, Foot, Starship, tmux, Zsh, and scripts configs into your home directory. It makes the tmux sessionizer executable and installs/updates TPM and Antidote; TPM installs the configured tmux plugins.
- Copies `keyd/default.conf` to `/etc/keyd/default.conf`, then enables and restarts keyd. Sets the listed global Git name, email, and defaults.
- Creates an Ed25519 SSH key if one isn't present, and copies its public key to the clipboard when running under Wayland. It may start the available user SSH agent service or add the key to an existing agent.
- Removes `~/.config/nvim/plugin/after/transparency.lua` if present, while preserving a regular file in the dotfiles backup.
- Tries a headless Lazy.nvim sync and checks `gh` authentication when those commands are available.

Existing non-symlinked config conflicts in the paths managed by the script are moved into a timestamped `~/.dotfiles_backup_*` directory before Stow runs. Re-running is intended to be safe: installed packages are skipped, Stow uses `--restow`, and existing TPM/Antidote checkouts are fast-forwarded when possible. Review the dry-run output and backup any important data before proceeding.

## What it does not do

- It does not clone this repository for you; clone it first. To use another checkout, set `DOTFILES_DIR=/path/to/dotfiles`.
- It does not install/update Omarchy itself or run a full system upgrade.
- It does not back up all of `$HOME`, Neovim's data/cache directories, or arbitrary files; only the listed conflicting config paths are backed up.
- It does not add your SSH key to GitHub or authenticate `gh`, reload Hyprland, or verify your monitor/session settings. Do those manually after setup.
- It does not guarantee every optional check succeeds. Read any `[WARN]` messages and handle them separately.

## Options and after setup

```bash
./bootstrap.sh --help       # Show available options
./bootstrap.sh --dry-run    # Preview without applying setup changes
./bootstrap.sh --yes        # Skip pacman confirmation; key creation remains manual
```

Afterward, add `~/.ssh/id_ed25519.pub` to GitHub, run `gh auth login`, run `hyprctl reload` in your Omarchy session, and check `git config --global user.email`.

For Omarchy 5 or later, first review the package, service, and config assumptions in `bootstrap.sh`. Run `--dry-run`, inspect its warnings, and confirm the dotfiles are still compatible before running it for real.
