return {
  -- Preselect first item (no auto-insert), Enter accepts, Tab stays normal, keep default snippet keys
  {
    "saghen/blink.cmp",
    opts = {
      completion = {
        list = {
          selection = {
            preselect = true,
            auto_insert = false,
          },
        },
      },
      keymap = {
        preset = "enter",
        ["<CR>"] = { "accept", "fallback" },
        ["<Tab>"] = { "fallback" },
        ["<S-Tab>"] = { "fallback" },
      },
    },
  },
}
