-- Fast, zero-dependency, transparent native statusline for Neovim 0.12.
-- Caches diagnostics and LSP client names per buffer on events so cursor movement
-- and scrolling perform virtually zero work.

local M = {}

local augroup = vim.api.nvim_create_augroup("nvim_statusline", { clear = true })

local mode_map = {
  n = { "NORMAL", "StlModeNormal" },
  no = { "O-PEND", "StlModeNormal" },
  nov = { "O-PEND", "StlModeNormal" },
  noV = { "O-PEND", "StlModeNormal" },
  ["no\22"] = { "O-PEND", "StlModeNormal" },
  niI = { "NORMAL", "StlModeNormal" },
  niR = { "NORMAL", "StlModeNormal" },
  niV = { "NORMAL", "StlModeNormal" },
  nt = { "NORMAL", "StlModeNormal" },
  i = { "INSERT", "StlModeInsert" },
  ic = { "INSERT", "StlModeInsert" },
  ix = { "INSERT", "StlModeInsert" },
  v = { "VISUAL", "StlModeVisual" },
  vs = { "VISUAL", "StlModeVisual" },
  V = { "V-LINE", "StlModeVisual" },
  Vs = { "V-LINE", "StlModeVisual" },
  ["\22"] = { "V-BLOCK", "StlModeVisual" },
  ["\22s"] = { "V-BLOCK", "StlModeVisual" },
  s = { "SELECT", "StlModeVisual" },
  S = { "S-LINE", "StlModeVisual" },
  ["\19"] = { "S-BLOCK", "StlModeVisual" },
  R = { "REPLACE", "StlModeReplace" },
  Rc = { "REPLACE", "StlModeReplace" },
  Rx = { "REPLACE", "StlModeReplace" },
  Rv = { "V-REPL", "StlModeReplace" },
  c = { "COMMAND", "StlModeCommand" },
  cv = { "COMMAND", "StlModeCommand" },
  ce = { "COMMAND", "StlModeCommand" },
  r = { "PROMPT", "StlModeCommand" },
  rm = { "MORE", "StlModeCommand" },
  ["r?"] = { "CONFIRM", "StlModeCommand" },
  ["!"] = { "SHELL", "StlModeTerminal" },
  t = { "TERMINAL", "StlModeTerminal" },
}

local diag_cache = {}
local lsp_cache = {}

local function get_fg(group, fallback)
  local ok, hl = pcall(vim.api.nvim_get_hl, 0, { name = group, link = false })
  if ok and hl.fg then
    return hl.fg
  end
  return fallback
end

local function setup_highlights()
  local bg = get_fg("Normal", nil)
  local base_bg = nil
  local ok_norm, norm = pcall(vim.api.nvim_get_hl, 0, { name = "Normal", link = false })
  if ok_norm then
    base_bg = norm.bg
  end
  local dark_fg = base_bg or 0x181414
  local muted = get_fg("Comment", bg)

  vim.api.nvim_set_hl(0, "StlModeNormal", { fg = dark_fg, bg = get_fg("Function", 0x7aa2f7), bold = true })
  vim.api.nvim_set_hl(0, "StlModeInsert", { fg = dark_fg, bg = get_fg("String", 0x9ece6a), bold = true })
  vim.api.nvim_set_hl(0, "StlModeVisual", { fg = dark_fg, bg = get_fg("Statement", 0xbb9af7), bold = true })
  vim.api.nvim_set_hl(0, "StlModeReplace", { fg = dark_fg, bg = get_fg("DiagnosticError", 0xf7768e), bold = true })
  vim.api.nvim_set_hl(0, "StlModeCommand", { fg = dark_fg, bg = get_fg("DiagnosticWarn", 0xe0af68), bold = true })
  vim.api.nvim_set_hl(0, "StlModeTerminal", { fg = dark_fg, bg = get_fg("Special", 0x7dcfff), bold = true })

  vim.api.nvim_set_hl(0, "StlMuted", { fg = muted })
  vim.api.nvim_set_hl(0, "StlGit", { fg = get_fg("DiagnosticInfo", muted), bold = true })
  vim.api.nvim_set_hl(0, "StlGitAdd", { fg = get_fg("GitSignsAdd", get_fg("String", muted)) })
  vim.api.nvim_set_hl(0, "StlGitChange", { fg = get_fg("GitSignsChange", get_fg("DiagnosticWarn", muted)) })
  vim.api.nvim_set_hl(0, "StlGitDelete", { fg = get_fg("GitSignsDelete", get_fg("DiagnosticError", muted)) })
  vim.api.nvim_set_hl(0, "StlDiagError", { fg = get_fg("DiagnosticError", 0xf7768e) })
  vim.api.nvim_set_hl(0, "StlDiagWarn", { fg = get_fg("DiagnosticWarn", 0xe0af68) })
  vim.api.nvim_set_hl(0, "StlDiagHint", { fg = get_fg("DiagnosticHint", 0x7dcfff) })
  vim.api.nvim_set_hl(0, "StlDiagInfo", { fg = get_fg("DiagnosticInfo", 0x7aa2f7) })
end

local function update_diagnostics(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    diag_cache[buf] = nil
    return
  end

  local counts = vim.diagnostic.count(buf)
  local parts = {}
  local sev = vim.diagnostic.severity

  if (counts[sev.ERROR] or 0) > 0 then
    parts[#parts + 1] = "%#StlDiagError# " .. counts[sev.ERROR]
  end
  if (counts[sev.WARN] or 0) > 0 then
    parts[#parts + 1] = "%#StlDiagWarn# " .. counts[sev.WARN]
  end
  if (counts[sev.HINT] or 0) > 0 then
    parts[#parts + 1] = "%#StlDiagHint# " .. counts[sev.HINT]
  end
  if (counts[sev.INFO] or 0) > 0 then
    parts[#parts + 1] = "%#StlDiagInfo# " .. counts[sev.INFO]
  end

  diag_cache[buf] = #parts > 0 and (table.concat(parts, " ") .. "%*") or ""
end

local function update_lsp(buf)
  if not vim.api.nvim_buf_is_valid(buf) then
    lsp_cache[buf] = nil
    return
  end

  local clients = vim.lsp.get_clients({ bufnr = buf })
  if #clients == 0 then
    lsp_cache[buf] = ""
    return
  end

  local names = {}
  for _, c in ipairs(clients) do
    names[#names + 1] = c.name
  end
  lsp_cache[buf] = "%#StlMuted# " .. table.concat(names, ",") .. "%*"
end

local function git_section(buf)
  local head = vim.b[buf].gitsigns_head
  if not head or head == "" then
    return ""
  end

  local parts = { "%#StlGit# " .. head .. "%*" }
  local d = vim.b[buf].gitsigns_status_dict
  if d then
    if (d.added or 0) > 0 then
      parts[#parts + 1] = "%#StlGitAdd#+" .. d.added .. "%*"
    end
    if (d.changed or 0) > 0 then
      parts[#parts + 1] = "%#StlGitChange#~" .. d.changed .. "%*"
    end
    if (d.removed or 0) > 0 then
      parts[#parts + 1] = "%#StlGitDelete#-" .. d.removed .. "%*"
    end
  end

  return " " .. table.concat(parts, " ") .. " %#StlMuted#│%*"
end

local function file_section(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name == "" then
    return " [No Name]"
  end

  local rel = vim.fn.fnamemodify(name, ":~:.")
  local flags = ""
  if vim.bo[buf].modified then
    flags = " ●"
  elseif vim.bo[buf].readonly or not vim.bo[buf].modifiable then
    flags = " "
  end

  return " " .. rel:gsub("%%", "%%%%") .. flags
end

function M.render()
  local buf = vim.api.nvim_get_current_buf()
  local mode = mode_map[vim.api.nvim_get_mode().mode] or { "NORMAL", "StlModeNormal" }

  local left = string.format("%%#%s# %s %%*%s%s", mode[2], mode[1], git_section(buf), file_section(buf))

  local right_parts = {}
  local diag = diag_cache[buf]
  if diag and diag ~= "" then
    right_parts[#right_parts + 1] = diag
  end
  local lsp = lsp_cache[buf]
  if lsp and lsp ~= "" then
    right_parts[#right_parts + 1] = lsp
  end
  local ft = vim.bo[buf].filetype
  if ft ~= "" then
    right_parts[#right_parts + 1] = "%#StlMuted#" .. ft .. "%*"
  end
  right_parts[#right_parts + 1] = "%#StlMuted#%l:%c %P%*"

  return left .. "%=" .. table.concat(right_parts, " %#StlMuted#│%* ") .. " "
end

function M.setup()
  _G.Statusline = M
  setup_highlights()

  vim.api.nvim_create_autocmd("ColorScheme", {
    group = augroup,
    callback = setup_highlights,
  })

  vim.api.nvim_create_autocmd({ "DiagnosticChanged", "BufEnter" }, {
    group = augroup,
    callback = function(args)
      update_diagnostics(args.buf)
    end,
  })

  vim.api.nvim_create_autocmd({ "LspAttach", "LspDetach", "BufEnter" }, {
    group = augroup,
    callback = function(args)
      vim.schedule(function()
        update_lsp(args.buf)
      end)
    end,
  })

  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = augroup,
    callback = function(args)
      diag_cache[args.buf] = nil
      lsp_cache[args.buf] = nil
    end,
  })

  vim.o.statusline = "%!v:lua.Statusline.render()"
end

return M
