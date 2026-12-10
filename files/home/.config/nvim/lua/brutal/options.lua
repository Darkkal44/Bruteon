local o = vim.o

-- Look
o.termguicolors = true
o.number = true
o.numberwidth = 4
o.cursorline = true
vim.opt.guicursor:append "a:Cursor"
o.signcolumn = "yes"
o.laststatus = 3
o.showtabline = 2
o.showmode = false
o.ruler = false
o.winborder = "rounded"
o.pumheight = 12
o.scrolloff = 6
o.wrap = false
vim.opt.fillchars = { eob = " " }
vim.opt.shortmess:append "sI"

-- Editing
o.clipboard = "unnamedplus"
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.softtabstop = 2
o.smartindent = true
o.ignorecase = true
o.smartcase = true
o.mouse = "a"
o.undofile = true
o.updatetime = 250
o.timeoutlen = 400
o.splitbelow = true
o.splitright = true
o.splitkeep = "screen"
o.confirm = true
vim.opt.whichwrap:append "<>[]hl"

vim.diagnostic.config {
  virtual_text = { prefix = "■" },
  severity_sort = true,
  float = { border = "rounded" },
  signs = { text = { "󰅚 ", "󰀪 ", "󰋽 ", "󰌶 " } },
}
