vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

-- Bootstrap
local lazypath = vim.fn.stdpath "data" .. "/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system { "git", "clone", "--filter=blob:none", "--branch=stable", "https://github.com/folke/lazy.nvim.git", lazypath }
end
vim.opt.rtp:prepend(lazypath)

require "brutal.options"
vim.cmd.colorscheme "brutal"

-- Plugins
require("lazy").setup("plugins", {
  ui = { border = "rounded" },
  change_detection = { notify = false },
  performance = {
    rtp = { disabled_plugins = { "gzip", "tarPlugin", "tohtml", "tutor", "zipPlugin" } },
  },
})

require "brutal.keymaps"
require "brutal.autocmds"
require("brutal.statusline").setup()
require("brutal.tabline").setup()
require("brutal.dashboard").setup()
require("brutal.theme").watch()
