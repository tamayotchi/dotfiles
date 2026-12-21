local js_formatters = { "biome", "prettierd", "prettier", stop_after_first = true }
local prettier_only = { "prettierd", "prettier", stop_after_first = true }

return {
  "stevearc/conform.nvim",
  event = "BufWritePre",
  cmd = "ConformInfo",
  init = function()
    vim.o.formatexpr = "v:lua.require'conform'.formatexpr()"
  end,
  keys = {
    {
      "<leader>fb",
      function()
        require("conform").format({ async = true, lsp_format = "fallback" })
      end,
      desc = "Format Buffer",
    },
  },
  opts = {
    default_format_opts = {
      lsp_format = "fallback",
    },
    format_on_save = function(bufnr)
      if vim.g.autoformat == false or vim.b[bufnr].autoformat == false then
        return
      end
      return {
        timeout_ms = 500,
        lsp_format = "fallback",
      }
    end,
    notify_on_error = true,
    notify_no_formatters = false,
    formatters = {
      -- Only use Biome in projects with an explicit biome.json{,c} config
      biome = {
        require_cwd = true,
      },
      stylua = {
        prepend_args = { "--indent-type", "Spaces", "--indent-width", "2" },
      },
    },
    formatters_by_ft = {
      bash = { "shfmt" },
      cpp = { "clang-format" },
      css = js_formatters,
      elixir = { "mix" },
      heex = { "mix" },
      html = prettier_only,
      javascript = js_formatters,
      javascriptreact = js_formatters,
      json = js_formatters,
      jsonc = js_formatters,
      lua = { "stylua" },
      markdown = prettier_only,
      scss = prettier_only,
      sh = { "shfmt" },
      terraform = { "terraform_fmt" },
      typescript = js_formatters,
      typescriptreact = js_formatters,
      yaml = prettier_only,
    },
  },
}
