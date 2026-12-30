# Dotfiles Manifest

These dotfiles target Arch Linux with Omarchy 4.6. Most configurations are
managed by GNU Stow as single-package directories mirroring `$HOME`; `keyd` is
copied to `/etc` with `sudo` instead.

## Managed packages

| Package            | Repository path                        | Target path                      | Method              | Notes                                                                                                               |
| :----------------- | :------------------------------------- | :------------------------------- | :------------------ | :------------------------------------------------------------------------------------------------------------------ |
| `nvim`             | `nvim/.config/nvim`                    | `~/.config/nvim`                 | `stow -t ~ nvim`    | LazyVim setup; personal options/keymaps/autocmds in `lua/config`, plugins in `lua/plugins`. Runtime data stays in `~/.local/share/nvim` and `~/.cache/nvim`. |
| `hypr`             | `hypr/.config/hypr`                    | `~/.config/hypr`                 | `stow -t ~ hypr`    | `hyprland.lua` requires the modular files: `monitors`, `input`, `bindings`, `looknfeel`, `autostart`, and `workspaces`. |
| `foot`             | `foot/.config/foot`                    | `~/.config/foot`                 | `stow -t ~ foot`    | Theme included from `~/.local/state/omarchy/current/theme/foot.ini`; alpha/blur and key bindings in `foot.ini`.     |
| `tmux`             | `tmux/.config/tmux`                    | `~/.config/tmux`                 | `stow -t ~ tmux`    | Main `tmux.conf` sources `conf.d/keybindings.conf`, `conf.d/status.conf`, and `conf.d/plugins.conf`. TPM plugins stay in `~/.tmux/plugins`. |
| `zsh`              | `zsh/.zshrc`, `zsh/.zsh_plugins.txt`   | `~/.zshrc`, `~/.zsh_plugins.txt` | `stow -t ~ zsh`     | Antidote plugin list with deferred heavy plugins; single-line Pure prompt. Static bundle cache lives in `~/.zsh_plugins.zsh`. |
| `scripts`          | `scripts/.local/bin/tmux-sessionizer`  | `~/.local/bin/tmux-sessionizer`  | `stow -t ~ scripts` | fzf project/session picker; also linked as `~/.local/bin/tmux-sessionizer.sh`.                                      |
| `keyd`             | `keyd/default.conf`                    | `/etc/keyd/default.conf`         | Copy (`sudo`)       | Caps Lock tap = Esc / hold = Ctrl; Esc = Caps Lock. Reload with `sudo systemctl restart keyd`.                       |

## Helper scripts and docs

| Path                 | Purpose                                                                 |
| :------------------- | :---------------------------------------------------------------------- |
| `bootstrap.sh`       | Full fresh-machine setup (packages, Stow, services, Git/SSH, checks).    |
| `stow-dotfiles.sh`   | Back up conflicts and restow `foot hypr nvim scripts tmux zsh`.          |
| `docs/`              | This manifest and setup notes; not stowed.                               |

## Backups and conflicts

Before Stow runs, `bootstrap.sh` and `stow-dotfiles.sh` move existing regular
files/directories at the managed target paths into a timestamped
`~/.dotfiles_backup_<timestamp>*` directory. Existing symlinks that already
point into this checkout are skipped, so both scripts can be re-run safely.
