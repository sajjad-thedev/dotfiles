return {
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
      "nvim-mini/mini.icons", -- or "nvim-tree/nvim-web-devicons"
    },
    opts = {
      -- Keep headings/tables clean in Catppuccin Mocha without heavy clutter
      heading = { enabled = true },
      code = { sign = false, style = "language" },
    },
    keys = {
      { "<leader>um", "<cmd>RenderMarkdown toggle<cr>", ft = "markdown", desc = "Toggle Markdown render" },
    },
  },
}
