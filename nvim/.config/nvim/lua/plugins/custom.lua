-- Personal plugin additions and behaviour overrides.
return {
  -- Seamless Ctrl+h/j/k/l navigation between Neovim splits and tmux panes.
  {
    "christoomey/vim-tmux-navigator",
    cmd = {
      "TmuxNavigateLeft",
      "TmuxNavigateDown",
      "TmuxNavigateUp",
      "TmuxNavigateRight",
    },
    keys = {
      { "<C-h>", "<cmd>TmuxNavigateLeft<cr>" },
      { "<C-j>", "<cmd>TmuxNavigateDown<cr>" },
      { "<C-k>", "<cmd>TmuxNavigateUp<cr>" },
      { "<C-l>", "<cmd>TmuxNavigateRight<cr>" },
    },
  },

  -- Show open buffers as tabs, but hide the tab bar when only one is open.
  {
    "akinsho/bufferline.nvim",
    enabled = true,
    opts = {
      options = {
        always_show_bufferline = false,
      },
    },
  },
}
