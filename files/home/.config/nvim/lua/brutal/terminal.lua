local M = {}
local terms, made = {}, {}

local function open(kind, buf)
  if kind == "float" then
    local w, h = math.floor(vim.o.columns * 0.8), math.floor(vim.o.lines * 0.75)
    return vim.api.nvim_open_win(buf, true, {
      relative = "editor", width = w, height = h,
      col = math.floor((vim.o.columns - w) / 2), row = math.floor((vim.o.lines - h) / 2) - 1,
      border = "rounded", title = " TERMINAL ", title_pos = "center",
    })
  end
  if kind == "bottom" then
    return vim.api.nvim_open_win(buf, true, { split = "below", height = math.floor(vim.o.lines * 0.3) })
  end
  return vim.api.nvim_open_win(buf, true, { split = "right", width = math.floor(vim.api.nvim_win_get_width(0) * 0.5) })
end

local function show(kind, buf)
  local fresh = not (buf and vim.api.nvim_buf_is_valid(buf))
  if fresh then buf = vim.api.nvim_create_buf(false, true) end
  if vim.bo.filetype == "NvimTree" and kind ~= "float" then vim.cmd.wincmd "p" end
  local win = open(kind, buf)
  if fresh then
    vim.fn.jobstart({ vim.o.shell }, { term = true })
    made[#made + 1] = { buf = buf, kind = kind }
    vim.api.nvim_create_autocmd("TermClose", {
      buffer = buf,
      callback = vim.schedule_wrap(function()
        if vim.api.nvim_buf_is_valid(buf) then pcall(vim.api.nvim_buf_delete, buf, { force = true }) end
      end),
    })
  end
  vim.wo[win][0].number = false
  vim.wo[win][0].relativenumber = false
  vim.wo[win][0].signcolumn = "no"
  vim.wo[win][0].cursorline = false
  vim.cmd.startinsert()
  return win, buf
end

-- New
function M.new(kind)
  show(kind)
end

-- Toggle
function M.toggle(kind)
  local t = terms[kind] or {}
  terms[kind] = t
  if t.win and vim.api.nvim_win_is_valid(t.win) and vim.api.nvim_win_get_buf(t.win) == t.buf then
    if not pcall(vim.api.nvim_win_close, t.win, true) then vim.cmd.enew() end
    t.win = nil
    return
  end
  t.win, t.buf = show(kind, t.buf)
end

-- Picker
function M.pick()
  local hidden = vim.tbl_filter(function(t)
    return vim.api.nvim_buf_is_valid(t.buf) and #vim.fn.win_findbuf(t.buf) == 0
  end, made)
  if #hidden == 0 then return vim.notify "No hidden terminals" end
  vim.ui.select(hidden, {
    prompt = "Terminals",
    format_item = function(t) return (vim.b[t.buf].term_title or "terminal") .. " (" .. t.kind .. ")" end,
  }, function(t)
    if t then show(t.kind, t.buf) end
  end)
end

return M
