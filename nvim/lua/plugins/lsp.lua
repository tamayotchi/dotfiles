-- Static completion capabilities matching blink.cmp so LSP servers initialize
-- with full completion support without eagerly loading blink.cmp before InsertEnter.
local blink_capabilities = {
  textDocument = {
    completion = {
      completionItem = {
        snippetSupport = true,
        commitCharactersSupport = false,
        documentationFormat = { "markdown", "plaintext" },
        deprecatedSupport = true,
        preselectSupport = false,
        tagSupport = { valueSet = { 1 } },
        insertReplaceSupport = true,
        resolveSupport = {
          properties = {
            "documentation",
            "detail",
            "additionalTextEdits",
            "command",
            "data",
          },
        },
        insertTextModeSupport = {
          valueSet = { 1 },
        },
        labelDetailsSupport = true,
      },
      completionList = {
        itemDefaults = {
          "commitCharacters",
          "editRange",
          "insertTextFormat",
          "insertTextMode",
          "data",
        },
      },
      contextSupport = true,
      insertTextMode = 1,
    },
  },
}

local mason_tools = {
  -- LSP servers
  "bash-language-server",
  "clangd",
  "dockerfile-language-server",
  "elixir-ls",
  "json-lsp",
  "lua-language-server",
  "pyright",
  "terraform-ls",
  "tsgo",
  -- Formatters
  "biome",
  "clang-format",
  "jq",
  "prettierd",
  "shfmt",
  "stylua",
  -- Linters
  "eslint_d",
  "jsonlint",
}

return {
  -- LSP configuration (Neovim 0.12 native vim.lsp.config / vim.lsp.enable)
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      diagnostics = {
        underline = true,
        update_in_insert = false,
        severity_sort = true,
        float = {
          border = "rounded",
          source = "if_many",
        },
        virtual_text = {
          spacing = 4,
          source = "if_many",
          prefix = "●",
        },
        signs = {
          text = {
            [vim.diagnostic.severity.ERROR] = " ",
            [vim.diagnostic.severity.WARN] = " ",
            [vim.diagnostic.severity.HINT] = " ",
            [vim.diagnostic.severity.INFO] = " ",
          },
        },
      },
      inlay_hints = {
        enabled = true,
        exclude = { "vue" },
      },
      servers = {
        bashls = {},
        biome = {},
        clangd = {},
        dockerls = {},
        elixirls = {},
        jsonls = {},
        pyright = {},
        terraformls = {},
        -- Native TypeScript 7 LSP (direct tsgo cmd avoids tsc.lua's synchronous --version probe)
        tsc = {
          cmd = { "tsgo", "--lsp", "--stdio" },
          root_dir = function(bufnr, on_dir)
            -- tsgo panics on unnamed buffers (uri "file://"), so never attach to them
            if vim.api.nvim_buf_get_name(bufnr) == "" then
              return
            end
            local project_root = vim.fs.root(bufnr, {
              { "tsconfig.json", "jsconfig.json" },
              { "package-lock.json", "yarn.lock", "pnpm-lock.yaml", "bun.lockb", "bun.lock", "package.json" },
              { ".git" },
            })
            local deno_root = vim.fs.root(bufnr, { "deno.json", "deno.jsonc", "deno.lock" })
            if deno_root and (not project_root or #deno_root >= #project_root) then
              return
            end
            on_dir(project_root or vim.fn.getcwd())
          end,
        },
        lua_ls = {
          settings = {
            Lua = {
              workspace = { checkThirdParty = false },
              completion = { callSnippet = "Replace" },
              doc = { privateName = { "^_" } },
              hint = {
                enable = true,
                setType = false,
                paramType = true,
                paramName = "Disable",
                semicolon = "Disable",
                arrayIndex = "Disable",
              },
            },
          },
        },
      },
    },
    config = function(_, opts)
      vim.diagnostic.config(opts.diagnostics)

      vim.api.nvim_create_user_command("LspInfo", function()
        vim.cmd("checkhealth vim.lsp")
      end, { desc = "Show LSP health/info" })

      local group = vim.api.nvim_create_augroup("nvim_lsp_attach", { clear = true })
      vim.api.nvim_create_autocmd("LspAttach", {
        group = group,
        callback = function(args)
          local buf = args.buf
          local function map(lhs, rhs, desc, mode)
            vim.keymap.set(mode or "n", lhs, rhs, { buffer = buf, desc = desc })
          end

          map("gd", vim.lsp.buf.definition, "Go to Definition")
          map("gD", vim.lsp.buf.declaration, "Go to Declaration")
          map("gI", vim.lsp.buf.implementation, "Go to Implementation")
          map("gy", vim.lsp.buf.type_definition, "Go to Type Definition")
          map("gr", vim.lsp.buf.references, "References")
          map("K", vim.lsp.buf.hover, "Hover")
          map("gK", vim.lsp.buf.signature_help, "Signature Help")
          map("<c-k>", vim.lsp.buf.signature_help, "Signature Help", "i")
          map("<leader>lca", vim.lsp.buf.code_action, "Code Action", { "n", "v" })
          map("<leader>lR", vim.lsp.buf.rename, "Rename Symbol")

          local client = vim.lsp.get_client_by_id(args.data.client_id)
          if client and client:supports_method("textDocument/inlayHint") then
            map("<leader>lh", function()
              vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = buf }), { bufnr = buf })
            end, "Toggle Inlay Hints")

            if
              opts.inlay_hints.enabled
              and vim.api.nvim_buf_line_count(buf) <= 5000
              and not vim.tbl_contains(opts.inlay_hints.exclude, vim.bo[buf].filetype)
            then
              vim.lsp.inlay_hint.enable(true, { bufnr = buf })
            end
          end
        end,
      })

      vim.lsp.config("*", { capabilities = blink_capabilities })

      local servers = {}
      for server, cfg in pairs(opts.servers) do
        if next(cfg) ~= nil then
          vim.lsp.config(server, cfg)
        end
        table.insert(servers, server)
      end
      vim.lsp.enable(servers)
    end,
  },

  -- Mason (100% lazy-loaded; binaries are already exposed on PATH in options.lua)
  {
    "williamboman/mason.nvim",
    cmd = { "Mason", "MasonUpdate", "MasonInstall", "MasonUninstall", "MasonLog", "MasonInstallTools" },
    keys = { { "<leader>cm", "<cmd>Mason<cr>", desc = "Mason" } },
    build = ":MasonUpdate",
    opts = {},
    config = function(_, opts)
      require("mason").setup(opts)

      vim.api.nvim_create_user_command("MasonInstallTools", function()
        local mr = require("mason-registry")
        mr.refresh(function()
          for _, tool in ipairs(mason_tools) do
            local ok, pkg = pcall(mr.get_package, tool)
            if ok and not pkg:is_installed() then
              pkg:install()
            end
          end
        end)
      end, { desc = "Install all configured Mason tools" })
    end,
  },

  -- Blink completion (strictly deferred until InsertEnter)
  {
    "Saghen/blink.cmp",
    event = "InsertEnter",
    dependencies = {
      "rafamadriz/friendly-snippets",
    },
    version = "*",
    opts = {
      keymap = {
        preset = "default",
        ["<C-y>"] = { "accept", "fallback" },
        ["<CR>"] = {},
      },
      appearance = {
        use_nvim_cmp_as_default = false,
        nerd_font_variant = "mono",
      },
      sources = {
        default = { "lsp", "path", "snippets", "buffer" },
        per_filetype = {
          lua = { inherit_defaults = true, "lazydev" },
        },
        providers = {
          lazydev = {
            name = "LazyDev",
            module = "lazydev.integrations.blink",
            score_offset = 100,
          },
        },
      },
      completion = {
        accept = {
          auto_brackets = { enabled = true },
        },
        menu = {
          draw = {
            treesitter = { "lsp" },
          },
        },
        documentation = {
          auto_show = true,
          auto_show_delay_ms = 200,
        },
      },
      signature = { enabled = true },
    },
  },
}
