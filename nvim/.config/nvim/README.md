# Neovim configuration

LazyVim-based configuration tracked in this dotfiles repository.

- `init.lua` loads `lua/config/lazy.lua`, which bootstraps lazy.nvim and LazyVim.
- `lua/config/` contains options, keymaps, autocmds, and remote/tmux clipboard
  integration.
- `lua/plugins/` contains plugin specs and personal overrides (theme list,
  Catppuccin Mocha, LSP/formatting, dashboard, Neo-tree, markdown, etc.).
- `stylua.toml` defines the Lua formatting style.

Plugin runtime data is intentionally not tracked here: Neovim stores it under
`~/.local/share/nvim` and `~/.cache/nvim`, while this config is stowed to
`~/.config/nvim`.
