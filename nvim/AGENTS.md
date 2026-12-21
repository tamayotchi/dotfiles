# AGENTS.md

This file provides guidance when working on this Neovim configuration.

## Architecture Overview

An ultra-fast, minimal Neovim 0.12+ configuration managed with `lazy.nvim`:

- **`init.lua`**: Enables `vim.loader` bytecode caching, loads `config`, bootstraps `lazy.nvim`, and disables unused built-in runtime plugins.
- **`lua/config/`**: Core configuration modules
  - `init.lua`: Loads options, keymaps, autocmds, event-driven autoreload, and native statusline
  - `options.lua`: Editor options, leader keys (`<Space>` / `\`), and Mason `PATH` wiring
  - `keymaps.lua`: Global keymaps (window sizing, buffer cycling, line movement, diagnostics, clipboard yank, autoformat toggle)
  - `autocmds.lua`: Highlight on yank, last cursor location, `<q>`-to-close windows, auto mkdir, and native Neovim 0.12 Treesitter highlighting/folding/indentexpr (with 5,000-line large-file guard)
  - `autoreload.lua`: Event-driven `vim.uv.new_fs_event()` directory watcher for instant external file reloads with zero idle polling
  - `statusline.lua`: Zero-dependency transparent native Lua statusline with event-cached diagnostics, LSP status, and git diff info
- **`lua/plugins/`**: Lazy-loaded plugin specifications (one module per feature)
- **`lazy-lock.json`**: Reproducible plugin versions

### Key Plugin Categories

- **LSP & Completion**: `lsp.lua` — Native `vim.lsp.config`/`vim.lsp.enable` with `nvim-lspconfig` server definitions, direct non-blocking `tsgo` TypeScript 7 config, 5,000-line inlay hint guard, lazy `mason.nvim` (`:MasonInstallTools`), and `blink.cmp` (deferred until `InsertEnter`)
- **Formatting**: `formatter.lua` — `conform.nvim` (Biome when `biome.json` is present, Prettier fallback, `stylua`, `shfmt`, `clang-format`, `mix`, `terraform_fmt`; toggleable with `<leader>uf`)
- **Linting**: `linter.lua` — `nvim-lint` (lazy-loaded on JS/TS/JSON; runs `eslint_d` only when an ESLint config exists)
- **Navigation & Search**: `snacks.nvim` (picker, explorer, `ui_select`, lazygit, notifier, words, bufdelete, bigfile, quickfile, indent without animations), `flash.nvim`, `harpoon.lua`, `tmux-navigator.lua`
- **Git**: `gitsigns.lua` (hunk navigation, blame, diff, GitHub/GitLab permalink copy) and `Snacks.lazygit`
- **UI & Editing**: `colorscheme.lua` (Omarchy theme integration + native transparency + live `:OmarchyColorscheme` reload), `which-key.lua`, `mini-ai.lua`, `mini-icons.lua`, `surround.lua`
- **AI & Tooling**: `pi.lua`, `treesitter.lua`, `lazydev.lua`

## Common Commands & Keymaps

### LSP & Diagnostics
- `gd` / `gD` / `gI` / `gy` — Definition / Declaration / Implementation / Type definition
- `gr` — References (default `gr*` prefixes removed for zero-delay triggering)
- `K` / `gK` / `<C-k>` (insert) — Hover / Signature help
- `<leader>lca` / `<leader>lR` / `<leader>lh` — Code action / Rename / Toggle inlay hints
- `]d` / `[d`, `]e` / `[e`, `]w` / `[w` — Next/previous diagnostic, error, warning

### Files, Search & Navigation
- `<leader>e` — Snacks file explorer
- `<leader>ff` / `<leader>fg` / `<leader><space>` / `<leader>?` / `<leader>/` / `<leader>fh` / `<leader>fr` — Snacks picker (files, live grep, buffers, recent files, buffer lines, help, resume)
- `s` / `S` / `r` (op) / `R` — Flash jump / Treesitter jump / remote flash
- `<leader>ha` / `<C-e>` — Harpoon add / menu
- `<leader>bd` / `[b` / `]b` — Delete buffer (preserving splits) / Previous / Next buffer
- `]r` / `[r` — Jump to next/previous word reference (`Snacks.words`)

### Formatting, Git, Notifications & Tools
- `<leader>fb` / `<leader>uf` — Format buffer / Toggle format on save
- `<leader>gg` / `<leader>gcf` — Lazygit / Changed files (`<leader>gb`, `<leader>gl`, `<leader>gR`, `<leader>gd`, `<leader>gp`, `[g`, `]g` for Gitsigns)
- `<leader>snh` / `<leader>snd` — Notification history / dismiss
- `<leader>aa` / `<leader>as` — `pi.nvim` ask / ask on selection
- `:MasonInstallTools` — Install all configured Mason servers, formatters, and linters
- `:TSEnsureInstalled` — Install all configured Treesitter parsers
- `:OmarchyColorscheme` — Hot-reload the active Omarchy theme
