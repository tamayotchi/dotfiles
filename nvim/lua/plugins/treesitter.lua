-- Native Neovim 0.12 Treesitter highlighting, folding, and indentexpr are
-- wired in lua/config/autocmds.lua using parsers/queries in stdpath("data")/site.
-- This spec keeps nvim-treesitter lazy for parser management and indentexpr.

local ensure_installed = {
  "bash",
  "c",
  "cpp",
  "diff",
  "eex",
  "elixir",
  "heex",
  "html",
  "javascript",
  "jsdoc",
  "json",
  "lua",
  "luadoc",
  "luap",
  "markdown",
  "markdown_inline",
  "printf",
  "python",
  "query",
  "regex",
  "toml",
  "tsx",
  "typescript",
  "vim",
  "vimdoc",
  "xml",
  "yaml",
}

return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    build = ":TSUpdate",
    cmd = { "TSUpdate", "TSInstall", "TSLog", "TSUninstall", "TSEnsureInstalled" },
    opts = {
      install_dir = vim.fn.stdpath("data") .. "/site",
    },
    config = function(_, opts)
      local treesitter = require("nvim-treesitter")
      treesitter.setup(opts)

      vim.api.nvim_create_user_command("TSEnsureInstalled", function()
        local installed = treesitter.get_installed()
        local missing = vim.tbl_filter(function(parser)
          return not vim.list_contains(installed, parser)
        end, ensure_installed)

        if #missing == 0 then
          vim.notify("All configured Treesitter parsers are installed", vim.log.levels.INFO)
          return
        end

        treesitter.install(missing)
      end, { desc = "Install missing configured Treesitter parsers" })
    end,
  },
  {
    "windwp/nvim-ts-autotag",
    ft = { "eex", "heex", "html", "javascriptreact", "typescriptreact", "xml" },
    opts = {},
  },
}
