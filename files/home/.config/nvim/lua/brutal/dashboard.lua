local M = {}

local logo = {
  "█▄▄ █▀█ █ █ ▀█▀ █▀▀ █▀█ █▄ █",
  "█▄█ █▀▄ █▄█  █  ██▄ █▄█ █ ▀█",
}

local items = {
  { "f", "󰈞  Find file", "Telescope find_files" },
  { "o", "󰄉  Recent files", "Telescope oldfiles" },
  { "w", "󰈭  Find word", "Telescope live_grep" },
  { "n", "󰝒  New file", "enew" },
  { "e", "󰙅  File tree", "NvimTreeToggle" },
  { "c", "󰒓  Config", "edit $MYVIMRC" },
  { "q", "󰩈  Quit", "qa" },
}

local ns = vim.api.nvim_create_namespace "brutal_dashboard"

function M.open()
  local start = vim.api.nvim_get_current_buf()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_set_current_buf(buf)
  if vim.api.nvim_buf_get_name(start) == "" and not vim.bo[start].modified then
    pcall(vim.api.nvim_buf_delete, start, {})
  end
  vim.bo[buf].bufhidden = "wipe"
  vim.bo[buf].filetype = "brutaldash"
  local win = vim.api.nvim_get_current_win()
  local saved = {}
  for k, v in pairs { number = false, relativenumber = false, cursorline = false, signcolumn = "no", list = false } do
    saved[k] = vim.wo[win][k]
    vim.wo[win][k] = v
  end

  local function draw()
    if not vim.api.nvim_buf_is_valid(buf) or not vim.api.nvim_win_is_valid(win) then return end
    local width, height = vim.api.nvim_win_get_width(win), vim.api.nvim_win_get_height(win)
    local lines, marks = {}, {}
    local function add(text, hls)
      local pad = math.max(0, math.floor((width - vim.fn.strdisplaywidth(text)) / 2))
      table.insert(lines, string.rep(" ", pad) .. text)
      for _, h in ipairs(hls or {}) do table.insert(marks, { #lines - 1, pad + h[1], pad + h[2], h[3] }) end
    end
    for _ = 1, math.max(0, math.floor((height - #logo - #items * 2 - 3) / 2)) do add "" end
    for _, l in ipairs(logo) do add(l, { { 0, #l, "BrLogo" } }) end
    add ""
    add ""
    for _, it in ipairs(items) do
      local key = " " .. it[1] .. " "
      local label = "  " .. it[2]
      label = label .. string.rep(" ", 24 - vim.fn.strdisplaywidth(label))
      add(label .. key, { { 0, #label, "BrText" }, { #label, #label + #key, "BrKey" } })
      add ""
    end
    vim.bo[buf].modifiable = true
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
    vim.bo[buf].modifiable = false
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for i, l in ipairs(lines) do
      if l:find(items[1][2], 1, true) then
        pcall(vim.api.nvim_win_set_cursor, win, { i, math.max(0, #(l:match "^ *") - 3) })
        break
      end
    end
    for _, m in ipairs(marks) do
      vim.api.nvim_buf_set_extmark(buf, ns, m[1], m[2], { end_col = m[3], hl_group = m[4] })
    end
  end

  draw()
  for _, it in ipairs(items) do
    vim.keymap.set("n", it[1], "<cmd>" .. it[3] .. "<cr>", { buffer = buf, nowait = true, silent = true })
  end
  vim.api.nvim_create_autocmd({ "VimResized", "WinResized" }, { buffer = buf, callback = draw })
  vim.api.nvim_create_autocmd("BufLeave", {
    buffer = buf,
    once = true,
    callback = function()
      if vim.api.nvim_win_is_valid(win) then
        for k, v in pairs(saved) do vim.wo[win][k] = v end
      end
    end,
  })
end

function M.setup()
  vim.api.nvim_create_autocmd("VimEnter", {
    callback = function()
      local empty = vim.fn.argc() == 0 and vim.api.nvim_buf_get_name(0) == "" and vim.api.nvim_buf_line_count(0) == 1 and vim.fn.getline(1) == ""
      if empty and #vim.api.nvim_list_uis() > 0 then M.open() end
    end,
  })
  vim.api.nvim_create_user_command("Dashboard", M.open, {})
end

return M
