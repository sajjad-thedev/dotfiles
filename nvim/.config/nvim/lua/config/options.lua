-- Options are automatically loaded before lazy.nvim startup.
require("config.remote_clipboard").setup()

local opt = vim.opt

-- Visual & scrolling polish
opt.relativenumber = true
opt.number = true
opt.scrolloff = 8 -- Keep 8 lines visible above/below cursor
opt.sidescrolloff = 8
opt.wrap = false -- No soft wrapping on long code lines
opt.colorcolumn = "90" -- Subtle guide line (optional: remove if you prefer clean)

-- Indentation defaults (overridden per filetype by autocmd below)
opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true

-- Responsive feel & splits
opt.timeoutlen = 300 -- Snappier `jk` escape without breaking chords
opt.splitright = true
opt.splitbelow = true
opt.undofile = true -- Persistent undo across restarts
