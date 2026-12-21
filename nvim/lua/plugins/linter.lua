local eslint_configs = {
  "eslint.config.js",
  "eslint.config.mjs",
  "eslint.config.cjs",
  "eslint.config.ts",
  ".eslintrc",
  ".eslintrc.js",
  ".eslintrc.cjs",
  ".eslintrc.json",
  ".eslintrc.yml",
  ".eslintrc.yaml",
}

local js_filetypes = {
  javascript = true,
  javascriptreact = true,
  typescript = true,
  typescriptreact = true,
}

return {
  "mfussenegger/nvim-lint",
  ft = { "javascript", "javascriptreact", "typescript", "typescriptreact", "json" },
  config = function()
    local lint = require("lint")

    lint.linters_by_ft = {
      javascript = { "eslint_d" },
      javascriptreact = { "eslint_d" },
      typescript = { "eslint_d" },
      typescriptreact = { "eslint_d" },
      json = { "jsonlint" },
    }

    local group = vim.api.nvim_create_augroup("nvim_lint", { clear = true })
    vim.api.nvim_create_autocmd({ "BufWritePost", "BufReadPost", "InsertLeave" }, {
      group = group,
      callback = function(args)
        local ft = vim.bo[args.buf].filetype
        if not lint.linters_by_ft[ft] then
          return
        end
        if js_filetypes[ft] and not vim.fs.root(args.buf, eslint_configs) then
          return
        end
        lint.try_lint()
      end,
    })
  end,
}
