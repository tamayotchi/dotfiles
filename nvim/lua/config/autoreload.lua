-- Event-driven buffer auto-reload using OS-native file watchers (libuv fs_event).
-- Replaces 1s polling timers with zero-idle-CPU directory watchers that react in ~50ms
-- to both in-place writes and atomic write+rename saves from external tools/agents.

local M = {}

local augroup = vim.api.nvim_create_augroup("nvim_autoreload", { clear = true })
local DEBOUNCE_MS = 50

---@type table<string, { handle: uv.uv_fs_event_t, files: table<string, table<integer, boolean>>, count: integer }>
local dir_watchers = {}
---@type table<integer, { dir: string, name: string }>
local buf_info = {}
---@type table<integer, boolean>
local pending_bufs = {}
---@type uv.uv_timer_t?
local debounce_timer = nil

local function can_check_buffer(buf)
  return vim.api.nvim_buf_is_valid(buf)
    and vim.api.nvim_buf_is_loaded(buf)
    and vim.api.nvim_buf_get_name(buf) ~= ""
    and vim.bo[buf].buftype == ""
    and not vim.bo[buf].modified
end

local function is_cmdline_active()
  return vim.fn.getcmdwintype() ~= "" or vim.fn.mode(true):sub(1, 1) == "c"
end

local function check_buf(buf)
  if can_check_buffer(buf) then
    pcall(vim.cmd, ("silent! checktime %d"):format(buf))
  end
end

local function flush_pending()
  if is_cmdline_active() then
    return
  end

  local bufs = pending_bufs
  pending_bufs = {}
  for buf in pairs(bufs) do
    check_buf(buf)
  end
end

local function schedule_flush()
  if not debounce_timer then
    debounce_timer = vim.uv.new_timer()
  end
  if not debounce_timer then
    return
  end
  debounce_timer:stop()
  debounce_timer:start(DEBOUNCE_MS, 0, vim.schedule_wrap(flush_pending))
end

local function unwatch_buf(buf)
  local info = buf_info[buf]
  if not info then
    return
  end
  buf_info[buf] = nil
  pending_bufs[buf] = nil

  local entry = dir_watchers[info.dir]
  if not entry then
    return
  end

  local file_bufs = entry.files[info.name]
  if file_bufs and file_bufs[buf] then
    file_bufs[buf] = nil
    entry.count = entry.count - 1
    if next(file_bufs) == nil then
      entry.files[info.name] = nil
    end
  end

  if entry.count <= 0 then
    pcall(entry.handle.stop, entry.handle)
    if not entry.handle:is_closing() then
      entry.handle:close()
    end
    dir_watchers[info.dir] = nil
  end
end

local function watch_buf(buf)
  unwatch_buf(buf)

  if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
    return
  end

  local raw = vim.api.nvim_buf_get_name(buf)
  if raw == "" or raw:match("^%w%w+://") then
    return
  end

  local path = vim.uv.fs_realpath(raw) or raw
  local dir = vim.fs.dirname(path)
  local name = vim.fs.basename(path)
  if not dir or dir == "" or not name or name == "" then
    return
  end

  local stat = vim.uv.fs_stat(dir)
  if not stat or stat.type ~= "directory" then
    return
  end

  local entry = dir_watchers[dir]
  if not entry then
    local handle = vim.uv.new_fs_event()
    if not handle then
      return
    end
    local ok = pcall(handle.start, handle, dir, {}, function(err, fname)
      if err or not fname then
        return
      end
      local current = dir_watchers[dir]
      local bufs = current and current.files[fname]
      if not bufs then
        return
      end
      for b in pairs(bufs) do
        pending_bufs[b] = true
      end
      schedule_flush()
    end)
    if not ok then
      if not handle:is_closing() then
        handle:close()
      end
      return
    end
    entry = { handle = handle, files = {}, count = 0 }
    dir_watchers[dir] = entry
  end

  entry.files[name] = entry.files[name] or {}
  entry.files[name][buf] = true
  entry.count = entry.count + 1
  buf_info[buf] = { dir = dir, name = name }
end

function M.check(buf)
  if is_cmdline_active() then
    return
  end

  if buf then
    check_buf(buf)
    return
  end

  for _, b in ipairs(vim.api.nvim_list_bufs()) do
    check_buf(b)
  end
end

function M.stop()
  if debounce_timer then
    debounce_timer:stop()
    if not debounce_timer:is_closing() then
      debounce_timer:close()
    end
    debounce_timer = nil
  end

  for dir, entry in pairs(dir_watchers) do
    pcall(entry.handle.stop, entry.handle)
    if not entry.handle:is_closing() then
      entry.handle:close()
    end
    dir_watchers[dir] = nil
  end
  buf_info = {}
  pending_bufs = {}
end

function M.setup()
  vim.o.autoread = true
  vim.api.nvim_clear_autocmds({ group = augroup })

  vim.api.nvim_create_autocmd({ "BufReadPost", "BufFilePost" }, {
    group = augroup,
    callback = function(event)
      watch_buf(event.buf)
    end,
  })

  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout", "BufUnload" }, {
    group = augroup,
    callback = function(event)
      unwatch_buf(event.buf)
    end,
  })

  vim.api.nvim_create_autocmd("BufEnter", {
    group = augroup,
    callback = function(event)
      M.check(event.buf)
    end,
  })

  vim.api.nvim_create_autocmd({ "FocusGained", "TermClose", "TermLeave" }, {
    group = augroup,
    callback = function()
      M.check()
    end,
  })

  vim.api.nvim_create_autocmd("VimLeavePre", {
    group = augroup,
    callback = M.stop,
  })
end

return M
