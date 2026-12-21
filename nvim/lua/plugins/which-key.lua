return {
  "folke/which-key.nvim",
  event = "VeryLazy",
  opts = {
    preset = "helix",
    delay = 0,
    triggers = {
      { "<leader>", mode = { "n", "v" } },
      { "<auto>", mode = "nxso" },
    },
    spec = {
      {
        mode = { "n", "v" },
        { "<leader>a", group = "AI" },
        { "<leader>b", group = "Buffers" },
        { "<leader>c", group = "Code" },
        { "<leader>f", group = "Find / Format" },
        { "<leader>g", group = "Git" },
        { "<leader>gc", group = "Changes" },
        { "<leader>h", group = "Harpoon" },
        { "<leader>l", group = "LSP" },
        { "<leader>q", group = "Quit" },
        { "<leader>s", group = "Search" },
        { "<leader>sn", group = "Notifications" },
        { "<leader>u", group = "UI / Toggle" },
        { "<leader>w", group = "Windows" },
        { "<leader>y", group = "Yank" },
        { "[", group = "Previous" },
        { "]", group = "Next" },
        { "g", group = "Goto" },
        { "z", group = "Fold" },
      },
    },
  },
  keys = {
    {
      "<leader>fk",
      function()
        require("which-key").show({ global = false })
      end,
      desc = "Show Buffer Keymaps",
    },
  },
}
