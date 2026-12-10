local M = {}

local function listed()
  return vim.tbl_filter(function(b) return vim.bo[b].buflisted and vim.bo[b].buftype ~= "quickfix" end, vim.api.nvim_list_bufs())
end

local function editor_window()
  if vim.bo.filetype ~= "NvimTree" then return end
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    local b = vim.api.nvim_win_get_buf(w)
    if vim.bo[b].filetype ~= "NvimTree" and vim.api.nvim_win_get_config(w).relative == "" then
      return vim.api.nvim_set_current_win(w)
    end
  end
end

function M.cycle(step)
  editor_window()
  local bufs = listed()
  if #bufs == 0 then return end
  local at = 1
  for i, b in ipairs(bufs) do
    if b == vim.api.nvim_get_current_buf() then at = i end
  end
  vim.api.nvim_set_current_buf(bufs[(at - 1 + step) % #bufs + 1])
end

function M.close(buf)
  if not buf then editor_window() end
  buf = buf or vim.api.nvim_get_current_buf()
  if vim.bo[buf].modified then
    local pick = vim.fn.confirm("Save changes?", "&Save\n&Discard\n&Cancel")
    if pick == 1 then
      local ok = pcall(vim.api.nvim_buf_call, buf, function() vim.cmd.write() end)
      if not ok then return vim.notify("Could not save buffer", vim.log.levels.ERROR) end
    elseif pick ~= 2 then
      return
    end
  end
  local others = vim.tbl_filter(function(b) return b ~= buf end, listed())
  for _, w in ipairs(vim.fn.win_findbuf(buf)) do
    local target = others[#others] or vim.api.nvim_create_buf(true, false)
    others[#others + 1] = target
    vim.api.nvim_win_set_buf(w, target)
  end
  if vim.api.nvim_buf_is_valid(buf) then pcall(vim.api.nvim_buf_delete, buf, { force = true }) end
end

_G.BrutalTab = function(buf)
  editor_window()
  vim.api.nvim_set_current_buf(buf)
end
_G.BrutalClose = function(buf) M.close(buf) end

function M.render()
  local out = {}
  for _, w in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.bo[vim.api.nvim_win_get_buf(w)].filetype == "NvimTree" then
      local width = vim.api.nvim_win_get_width(w) + 1
      table.insert(out, "%#BrBar#" .. string.rep(" ", math.max(0, math.floor((width - 10) / 2))) .. "%#BrText# EXPLORER%#BrBar#" .. string.rep(" ", math.max(0, width - 9 - math.floor((width - 10) / 2))))
    end
  end
  local bufs = listed()
  local current = vim.api.nvim_get_current_buf()
  local room = math.max(1, math.floor((vim.o.columns - 36) / 22))
  local at = 1
  for i, b in ipairs(bufs) do
    if b == current then at = i end
  end
  local first = math.max(1, math.min(at - math.floor(room / 2), #bufs - room + 1))
  for i = first, math.min(#bufs, first + room - 1) do
    local b = bufs[i]
    local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(b), ":t")
    if name == "" then name = "empty" end
    if vim.fn.strchars(name) > 16 then name = vim.fn.strcharpart(name, 0, 15) .. "…" end
    name = name:gsub("%%", "%%%%")
    local hl = b == current and "BrPeach" or "BrTab"
    local mark = vim.bo[b].modified and "●" or "󰅖"
    local cap = "%#" .. hl .. "Cap#"
    table.insert(out, "%#BrBar# " .. cap .. "\u{e0b6}%" .. b .. "@v:lua.BrutalTab@%#" .. hl .. "#" .. name .. " %X%" .. b .. "@v:lua.BrutalClose@" .. mark .. "%X" .. cap .. "\u{e0b4}")
  end
  table.insert(out, "%#BrBar#%=")
  return table.concat(out)
end

function M.setup()
  vim.o.tabline = "%!v:lua.require'brutal.tabline'.render()"
end

return M
