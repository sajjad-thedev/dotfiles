# Omarchy 4.6 Dotfiles Manifest

These are my dotfiles for Omarchy 4.6, which are managed using GNU Stow and some dotfiles are copied with sudo to their destination path. The following table lists the packages, their repository paths, target paths, installation methods, and any relevant notes.

- Note:
  Before stowing the dotfiles, ensure that you have removed any existing configurations in the target paths to avoid conflicts. Use `rm -rf` to delete the existing directories or files as specified in the notes column.

# Dotfiles Manifest (GNU Stow)

| Package            | Repo Path                             | Target Path                     | Method               | Notes                                                                                                                |
| :----------------- | :------------------------------------ | :------------------------------ | :------------------- | :------------------------------------------------------------------------------------------------------------------- |
| `nvim`             | `nvim/.config/nvim`                   | `~/.config/nvim`                | `stow -t ~ nvim`     | Delete `~/.config/nvim` and `~/.local/share/nvim` and `~/.cache/nvim` with `rm -rf` before stowing the nvim dotfiles |
| `hypr`             | `hypr/.config/hypr`                   | `~/.config/hypr`                | `stow -t ~ hypr`     | Delete `~/.config/hypr/` with `rm -rf` before stow hypr                                                              |
| `foot`             | `foot/.config/foot`                   | `~/.config/foot`                | `stow -t ~ foot`     | Includes `alpha` and blur settings                                                                                   |
| `starship`         | `starship/.config/starship.toml`      | `~/.config/starship.toml`       | `stow -t ~ starship` | Prompt theme                                                                                                         |
| `tmux`             | `tmux/.tmux.conf`                     | `~/.tmux.conf`                  | `stow -t ~ tmux`     | Or `.config/tmux/` if using XDG                                                                                      |
| `zsh`              | `zsh/.zshrc`                          | `~/.zshrc`                      | `stow -t ~ zsh`      | Antidote/Oh My Zsh + Starship init                                                                                   |
| `keyd`             | `keyd/default.conf`                   | `/etc/keyd/default.conf`        | Copy (`sudo`)        | Reload with `sudo systemctl restart keyd`                                                                            |
| `tmux-sessionizer` | `scripts/.local/bin/tmux-sessionizer` | `~/.local/bin/tmux-sessionizer` | `stow -t ~ scripts`  | make sure ~/.local/bin exists before stowing                                                                         |
