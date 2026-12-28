-- ~/.config/nvim/lua/config/options.lua

local opt = vim.opt
local g = vim.g

opt.shell = "/bin/bash"

-- Basic
opt.encoding = "utf-8"
opt.mouse = "a"
opt.number = true
opt.cursorline = true
opt.hidden = true

opt.tabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.smarttab = true

opt.autoindent = true
opt.smartindent = true
opt.backspace = { "indent", "eol", "start" }

opt.hlsearch = true
opt.incsearch = true
opt.ignorecase = true
opt.smartcase = true

opt.autoread = true
opt.updatetime = 300
opt.laststatus = 2
opt.showcmd = true

-- wrapping/formatting
opt.formatoptions:remove({ "t" })

-- listchars
opt.list = true
opt.listchars = {
  nbsp = "⦸",
  tab = "▷┅",
  extends = "»",
  precedes = "«",
  trail = "•",
}

-- splits
opt.splitbelow = true
opt.splitright = true

-- bell
opt.belloff = "all"

-- breakindent
opt.breakindent = true
opt.breakindentopt = "shift:2"

-- textwidth / colorcolumn
opt.textwidth = 100
opt.colorcolumn = "100"

-- folding
opt.foldmethod = "indent"
opt.foldlevelstart = 99

-- colors
opt.termguicolors = true
opt.background = "dark"

-- -----------------------------------------------------------------------------
-- Swap / Backup / Undo в отдельный cache
-- -----------------------------------------------------------------------------

local state = vim.fn.stdpath("state")

vim.opt.swapfile = true
vim.opt.directory = {
  state .. "/swap//",
}

vim.opt.backupcopy = "yes"
vim.opt.backup = true
vim.opt.backupdir = {
  state .. "/backup//",
}

vim.opt.undofile = true
vim.opt.undodir = {
  state .. "/undo//",
}

-- Plugin globals/configs (Vimscript plugins)

-- numbers.vim (не включать нумерацию строк в боковых панелях и служебных окнах)
g.numbers_exclude = {
  "DiffviewFiles",
  "DiffviewFileHistory",
  "lazygit",
  "NvimTree",
  "aerial",
  "qf",
  "help",
  "lazy",
  "TelescopePrompt",
  "unite",
  "tagbar",
  "startify",
  "gundo",
  "vimshell",
  "w3m",
  "nerdtree",
  "Mundo",
  "MundoDiff",
}

-- EasyMotion
g.EasyMotion_do_mapping = 0
g.EasyMotion_use_smartsign_us = 1
g.EasyMotion_smartcase = 1

-- Tmux navigator
g.tmux_navigator_no_mappings = 1

-- Antigravity CLI (agy) tmux integration (true/false)
g.agy_enabled = true

-- Neovide
g.neovide_refresh_rate = 165
g.neovide_no_idle = true
g.neovide_remember_window_size = true

vim.opt.clipboard = "unnamedplus"
