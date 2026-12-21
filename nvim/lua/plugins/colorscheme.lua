local omarchy_theme_files = {
  vim.fn.expand("~/.local/state/omarchy/current/theme/neovim.lua"),
  vim.fn.expand("~/.config/omarchy/current/theme/neovim.lua"),
}

local transparent_groups = {
  "Normal",
  "NormalNC",
  "NormalFloat",
  "FloatBorder",
  "Pmenu",
  "Terminal",
  "EndOfBuffer",
  "FoldColumn",
  "Folded",
  "SignColumn",
  "LineNr",
  "CursorLineNr",
  "StatusLine",
  "StatusLineNC",
  "CursorLine",
  "WhichKeyFloat",
}

local function notify(message, level)
  vim.schedule(function()
    vim.notify(message, level or vim.log.levels.WARN, { title = "Colorscheme" })
  end)
end

local function apply_transparency()
  for _, group in ipairs(transparent_groups) do
    local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
    if ok and hl.bg ~= nil then
      hl.bg = nil
      pcall(vim.api.nvim_set_hl, 0, group, hl)
    end
  end
end

local function active_omarchy_theme_file()
  for _, path in ipairs(omarchy_theme_files) do
    if vim.uv.fs_stat(path) then
      return path
    end
  end
  return nil
end

local function read_theme_file(file)
  if not file then
    return {}, {}
  end

  local ok, specs = pcall(dofile, file)
  if not ok or type(specs) ~= "table" then
    notify("Could not load " .. file .. ": " .. tostring(specs))
    return {}, {}
  end

  local theme_specs = {}
  local lazyvim_opts = {}

  for _, spec in ipairs(specs) do
    if type(spec) == "table" then
      if spec[1] == "LazyVim/LazyVim" then
        if type(spec.opts) == "table" then
          lazyvim_opts = vim.tbl_deep_extend("force", lazyvim_opts, spec.opts)
        end
      else
        table.insert(theme_specs, spec)
      end
    end
  end

  return theme_specs, lazyvim_opts
end

local function resolve_plugin_name(spec)
  local lazy_plugins = require("lazy.core.config").plugins
  local candidates = {}

  if type(spec[1]) == "string" then
    table.insert(candidates, spec[1]:match("/([^/]+)$") or spec[1])
  end
  if type(spec.name) == "string" then
    table.insert(candidates, spec.name)
    table.insert(candidates, spec.name .. ".nvim")
  end

  for _, name in ipairs(candidates) do
    if lazy_plugins[name] then
      return name
    end
  end
  return candidates[1]
end

local function apply_spec_config(spec, plugin_name)
  if type(spec.config) == "function" then
    pcall(spec.config, spec, spec.opts)
    return
  end

  if type(spec.opts) ~= "table" then
    return
  end

  local mod = spec.main or spec.name or (plugin_name and plugin_name:gsub("%.nvim$", ""))
  if not mod then
    return
  end

  local opts = spec.opts
  if mod == "aether" then
    -- Enable native transparency directly in aether to avoid redundant highlight rewrites
    opts = vim.tbl_deep_extend("force", {
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
    }, opts)
  end

  local ok, m = pcall(require, mod)
  if ok and type(m) == "table" and type(m.setup) == "function" then
    pcall(m.setup, opts)
  end
end

local function apply_colorscheme(reset)
  if reset then
    vim.cmd("highlight clear")
    if vim.fn.exists("syntax_on") == 1 then
      vim.cmd("syntax reset")
    end
    vim.o.background = "dark"
  end

  local file = active_omarchy_theme_file()
  local theme_specs, lazyvim_opts = read_theme_file(file)

  local loaded = {}
  for _, spec in ipairs(theme_specs) do
    local name = resolve_plugin_name(spec)
    if name and not loaded[name] then
      loaded[name] = true
      pcall(require("lazy").load, { plugins = { name } })
      apply_spec_config(spec, name)
    end
  end

  local cs = lazyvim_opts.colorscheme
  if type(cs) == "function" then
    cs()
  elseif type(cs) == "string" and cs ~= "" then
    vim.cmd.colorscheme(cs)
  else
    pcall(require("lazy").load, { plugins = { "tokyonight.nvim" } })
    vim.cmd.colorscheme("tokyonight")
  end
end

-- Keep only aether (powers most Omarchy themes), tokyonight fallback, and any
-- currently active external Omarchy theme spec—avoiding 14+ idle theme repos.
local specs = {
  { "bjarneo/aether.nvim", branch = "v3", lazy = true, priority = 1000 },
  {
    "folke/tokyonight.nvim",
    lazy = true,
    priority = 1000,
    opts = { style = "moon", transparent = true },
  },
}

local active_specs = read_theme_file(active_omarchy_theme_file())
for _, spec in ipairs(active_specs) do
  local repo = type(spec[1]) == "string" and spec[1] or nil
  local is_known = repo and (repo:match("aether%.nvim$") or repo:match("tokyonight%.nvim$"))
  if repo and not is_known then
    local copy = vim.deepcopy(spec)
    copy.lazy = true
    copy.priority = copy.priority or 1000
    table.insert(specs, copy)
  end
end

table.insert(specs, {
  name = "omarchy-colorscheme-loader",
  dir = vim.fn.stdpath("config"),
  lazy = false,
  priority = 1000,
  config = function()
    local group = vim.api.nvim_create_augroup("nvim_colorscheme_transparency", { clear = true })
    vim.api.nvim_create_autocmd("ColorScheme", {
      group = group,
      callback = apply_transparency,
    })

    local ok, err = pcall(apply_colorscheme, false)
    if not ok then
      notify("Could not apply colorscheme: " .. tostring(err))
      pcall(require("lazy").load, { plugins = { "tokyonight.nvim" } })
      pcall(vim.cmd.colorscheme, "tokyonight")
    end

    -- Expose RPC pipe so ~/.config/omarchy/hooks/theme-set.d/nvim can hot-reload themes
    local server_dir = (vim.env.XDG_RUNTIME_DIR or vim.fn.stdpath("run")) .. "/nvim-omarchy"
    vim.fn.mkdir(server_dir, "p")
    local server = server_dir .. "/" .. vim.fn.getpid() .. ".pipe"
    pcall(vim.fn.delete, server)
    pcall(vim.fn.serverstart, server)

    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = group,
      callback = function()
        pcall(vim.fn.delete, server)
      end,
    })

    vim.api.nvim_create_user_command("OmarchyColorscheme", function()
      local reload_ok, reload_err = pcall(apply_colorscheme, true)
      if not reload_ok then
        notify("Could not reload colorscheme: " .. tostring(reload_err))
      end
    end, { desc = "Reload colorscheme from Omarchy active theme" })
  end,
})

return specs
