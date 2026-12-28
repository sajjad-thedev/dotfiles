-- Keymaps are automatically loaded on the VeryLazy event
-- Default keymaps that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/keymaps.lua
-- Add any additional keymaps here

-- Add a keymap for escaping to normal mode using 'jk' in insert mode
vim.keymap.set("i", "jk", "<Esc>", { noremap = true, silent = true })

local map = vim.keymap.set

-- Exit insert mode with 'jk' and append semicolon at end of line with Ctrl+;
map("i", "jk", "<Esc>", { desc = "Exit insert mode" })
map("i", "<C-;>", "<Esc>A;<Esc>", { desc = "Append semicolon at end of line and exit insert mode" })

-- Search & file/window flow
map("n", "<esc>", "<cmd>nohlsearch<cr>", { desc = "clear search highlight" })

-- Better visual indentation & line movement
map("v", "<", "<gv", { desc = "Indent left and keep selection" })
map("v", ">", ">gv", { desc = "Indent right and keep selection" })
map("v", "J", ":m '>+1<cr>gv=gv", { desc = "Move selection down" })
map("v", "K", ":m '<-2<cr>gv=gv", { desc = "Move selection up" })

-- Centered jumps & search navigation
map("n", "<C-d>", "<C-d>zz", { desc = "Half-page down (centered)" })
map("n", "<C-u>", "<C-u>zz", { desc = "Half-page up (centered)" })
map("n", "n", "nzzzv", { desc = "Next search result (centered)" })
map("n", "N", "Nzzzv", { desc = "Prev search result (centered)" })

-- Clipboard & non-destructive paste
map({ "n", "v" }, "<leader>y", '"+y', { desc = "Yank to system clipboard" })
map("n", "<leader>Y", '"+Y', { desc = "Yank line to system clipboard" })
map("x", "<leader>p", '"_dP', { desc = "Paste without overwriting register" })

-- Diagnostics & quick navigation
map("n", "<leader>xx", vim.diagnostic.open_float, { desc = "Line diagnostic float" })
map("n", "[d", vim.diagnostic.jump, { desc = "Previous diagnostic" })
map("n", "]d", vim.diagnostic.jump, { desc = "Next diagnostic" })

-- Select all text in the buffer
map("n", "<leader>aa", "ggVG", { desc = "Select all" })
