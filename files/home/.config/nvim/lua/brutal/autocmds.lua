local au = vim.api.nvim_create_autocmd
local group = vim.api.nvim_create_augroup("brutal", { clear = true })

au("TextYankPost", { group = group, callback = function() vim.hl.on_yank { higroup = "IncSearch", timeout = 160 } end })

-- Cursor restore
au("BufReadPost", {
  group = group,
  callback = function(a)
    local mark = vim.api.nvim_buf_get_mark(a.buf, '"')
    if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count(a.buf) then
      pcall(vim.api.nvim_win_set_cursor, 0, mark)
    end
  end,
})

-- Treesitter
au("FileType", { group = group, callback = function(a) pcall(vim.treesitter.start, a.buf) end })

au("FileType", {
  group = group,
  pattern = { "help", "qf", "lspinfo", "checkhealth", "man" },
  callback = function(a) vim.keymap.set("n", "q", "<cmd>close<cr>", { buffer = a.buf, silent = true }) end,
})
