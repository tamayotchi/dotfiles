local function git(dir, args)
  local cmd = vim.list_extend({ "git", "-C", dir }, args)
  local result = vim.system(cmd, { text = true }):wait()
  if result.code ~= 0 then
    return nil
  end
  return vim.trim(result.stdout or "")
end

local function web_url(remote)
  remote = remote:gsub("%.git$", "")
  local host, path = remote:match("^[^@/]+@([^:/]+):(.+)$")
  if not host then
    local rest = remote:match("^%w+://(.+)$")
    if rest then
      rest = rest:gsub("^[^/@]*@", "")
      host, path = rest:match("^([^/]+)/(.+)$")
    end
  end
  if not host then
    return nil
  end
  return "https://" .. host .. "/" .. path
end

local function copy_permalink()
  local filepath = vim.fn.expand("%:p")
  local dir = vim.fn.fnamemodify(filepath, ":h")
  local line = vim.api.nvim_win_get_cursor(0)[1]

  local rel_path = git(dir, { "ls-files", "--full-name", "--", filepath })
  if not rel_path or rel_path == "" then
    vim.notify("File is not tracked by git", vim.log.levels.ERROR)
    return
  end

  local remote = git(dir, { "remote", "get-url", "origin" })
  local base = remote and web_url(remote)
  if not base then
    vim.notify("Unsupported or missing git remote", vim.log.levels.ERROR)
    return
  end

  local head = git(dir, { "symbolic-ref", "--short", "refs/remotes/origin/HEAD" })
  local branch = head and head:match("origin/(.+)")
  if not branch then
    vim.notify("Could not detect default branch", vim.log.levels.ERROR)
    return
  end

  local permalink = string.format("%s/blob/%s/%s#L%d", base, branch, rel_path, line)
  vim.fn.setreg("+", permalink)
  vim.notify("Copied permalink: " .. permalink)
end

return {
  "lewis6991/gitsigns.nvim",
  event = "VeryLazy",
  opts = {
    on_attach = function(bufnr)
      local gitsigns = require("gitsigns")
      local function map(lhs, rhs, desc)
        vim.keymap.set("n", lhs, rhs, { buffer = bufnr, desc = desc })
      end

      map("[g", function()
        gitsigns.nav_hunk("prev")
      end, "Previous Hunk")
      map("]g", function()
        gitsigns.nav_hunk("next")
      end, "Next Hunk")
      map("<leader>gb", gitsigns.blame, "Blame Buffer")
      map("<leader>gl", gitsigns.blame_line, "Blame Line")
      map("<leader>gR", gitsigns.reset_hunk, "Reset Hunk")
      map("<leader>gd", gitsigns.diffthis, "Diff This")
      map("<leader>gp", copy_permalink, "Copy Permalink")
    end,
  },
}
