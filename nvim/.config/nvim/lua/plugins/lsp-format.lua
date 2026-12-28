return {
  -- 1. Auto-install LSP servers, formatters, and linters via Mason
  {
    "WhoIsSethDaniel/mason-tool-installer.nvim",
    dependencies = {
      "mason-org/mason.nvim",
      "mason-org/mason-lspconfig.nvim",
    },
    opts = {
      ensure_installed = {
        -- Python
        "basedpyright",
        "ruff",
        -- C / C++
        "clangd",
        "clang-format",
        -- Web / Config
        "vtsls",
        "html-lsp",
        "css-lsp",
        "json-lsp",
        "prettier",
      },
      auto_update = false,
      run_on_start = true,
      start_delay = 2000,
    },
  },

  -- 2. LSP server configuration (Java intentionally excluded)
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        basedpyright = {
          settings = {
            basedpyright = {
              analysis = {
                typeCheckingMode = "basic",
                autoSearchPaths = true,
                useLibraryCodeForTypes = true,
              },
            },
          },
        },
        ruff = {},
        clangd = {
          cmd = {
            "clangd",
            "--background-index",
            "--clang-tidy",
            "--header-insertion=iwyu",
            "--completion-style=detailed",
          },
        },
        vtsls = {},
        html = {},
        cssls = {},
        jsonls = {},
      },
    },
  },

  -- 3. Formatters per filetype (conform.nvim)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        c = { "clang-format" },
        cpp = { "clang-format" },
        python = { "ruff_format", "ruff_organize_imports" },
        javascript = { "prettier" },
        typescript = { "prettier" },
        javascriptreact = { "prettier" },
        typescriptreact = { "prettier" },
        html = { "prettier" },
        css = { "prettier" },
        json = { "prettier" },
        jsonc = { "prettier" },
        markdown = { "prettier" },
      },
    },
  },
}
