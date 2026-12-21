-- Leader & global settings
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.autoformat = true
vim.g.markdown_recommended_style = 0

-- Expose Mason binaries on PATH without loading mason.nvim at startup
local mason_bin = vim.fn.stdpath("data") .. "/mason/bin"
if not (vim.env.PATH or ""):find(mason_bin, 1, true) then
  vim.env.PATH = mason_bin .. ":" .. (vim.env.PATH or "")
end

local opt = vim.opt

-- Line numbers
opt.number = true
opt.relativenumber = true

-- Tabs & indentation
opt.tabstop = 2
opt.softtabstop = 2
opt.shiftwidth = 2
opt.expandtab = true
opt.smartindent = true
opt.shiftround = true

-- Line wrapping
opt.wrap = false
opt.linebreak = true
opt.breakindent = true

-- Search
opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = false

-- Viewport & cursor
opt.cursorline = true
opt.scrolloff = 4
opt.sidescrolloff = 8
opt.smoothscroll = true

-- Appearance
opt.termguicolors = true
opt.signcolumn = "yes"
opt.list = true
opt.conceallevel = 2
opt.ruler = false
opt.fillchars = {
  fold = " ",
  foldsep = " ",
  diff = "╱",
  eob = " ",
}

-- Splits
opt.splitbelow = true
opt.splitright = true
opt.splitkeep = "screen"
opt.winminwidth = 5

-- Folding (upgraded to Treesitter expr per buffer in autocmds.lua)
opt.foldmethod = "indent"
opt.foldlevel = 99
opt.foldlevelstart = 99
opt.foldtext = ""

-- Status
opt.laststatus = 3
opt.showmode = false

-- Completion
opt.completeopt = "menu,menuone,noselect"
opt.pumblend = 10
opt.pumheight = 10
opt.shortmess:append({ c = true, C = true })

-- Behavior
opt.autoread = true
opt.autowrite = true
opt.confirm = true
opt.mouse = "a"
opt.undofile = true
opt.undolevels = 10000
opt.updatetime = 200
opt.timeoutlen = 300
opt.clipboard = ""

-- Formatting & grep
opt.formatoptions = "jcroqlnt"
opt.grepformat = "%f:%l:%c:%m"
opt.grepprg = "rg --vimgrep"

-- Misc
opt.inccommand = "nosplit"
opt.jumpoptions = "view"
opt.sessionoptions = { "buffers", "curdir", "tabpages", "winsize", "help", "globals", "skiprtp", "folds" }
opt.virtualedit = "block"
opt.wildmode = "longest:full,full"
