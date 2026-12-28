-- Custom dashboard header ("SAJJAD") + minimal menu
return {

  {
    "folke/snacks.nvim",
    opts = {
      dashboard = {
        preset = {
          header = [[
 ███████╗ █████╗      ██╗     ██╗ █████╗ ██████╗ 
 ██╔════╝██╔══██╗     ██║     ██║██╔══██╗██╔══██╗
 ███████╗███████║     ██║     ██║███████║██║  ██║
 ╚════██║██╔══██║██   ██║██   ██║██╔══██║██║  ██║
 ███████║██║  ██║╚█████╔╝╚█████╔╝██║  ██║██████╔╝
 ╚══════╝╚═╝  ╚═╝ ╚════╝  ╚════╝ ╚═╝  ╚═╝╚═════╝ 
          ]],
          keys = {
            { icon = " ", key = "f", desc = "Find File", action = ":lua Snacks.dashboard.pick('files')" },
            { icon = " ", key = "n", desc = "New File", action = ":ene | startinsert" },
            { icon = " ", key = "s", desc = "Restore Session", section = "session" },
            { icon = "󰒲 ", key = "l", desc = "Lazy", action = ":Lazy", enabled = package.loaded.lazy ~= nil },
            {
              icon = " ",
              key = "c",
              desc = "Config",
              action = ":lua Snacks.dashboard.pick('files', {cwd = vim.fn.stdpath('config')})",
            },
            { icon = " ", key = "q", desc = "Quit", action = ":qa" },
          },
        },
      },
    },
  },
}
