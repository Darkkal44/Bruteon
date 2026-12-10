local M = {}

local modes = {
  n = { "NORMAL", "BrPeach" }, i = { "INSERT", "BrMint" }, v = { "VISUAL", "BrLavender" },
  V = { "V-LINE", "BrLavender" }, ["\22"] = { "V-BLOCK", "BrLavender" }, c = { "COMMAND", "BrYellow" },
  R = { "REPLACE", "BrRose" }, t = { "TERMINAL", "BrMint" }, s = { "SELECT", "BrLavender" },
}

local function block(hl, text)
  return "%#" .. hl .. "Cap#\u{e0b6}%#" .. hl .. "#" .. text .. "%#" .. hl .. "Cap#\u{e0b4}%#BrBar# "
end

local function clean(s)
  return (s:gsub("%%", "%%%%"))
end

function M.render()
  local m = modes[vim.fn.mode()] or modes.n
  local out = { "%#BrBar# ", block(m[2], m[1]) }

  if vim.bo.filetype == "brutaldash" then
    table.insert(out, "%=" .. block("BrLavender", "󰉋 " .. clean(vim.fn.fnamemodify(vim.fn.getcwd(), ":t"))))
    return table.concat(out)
  end

  local name = vim.fn.expand "%:t"
  if name == "" then name = "empty" end
  if vim.bo.filetype == "TelescopePrompt" then name = "search" end
  local icon = ""
  local ok, icons = pcall(require, "nvim-web-devicons")
  if ok then icon = (icons.get_icon(name) or "󰈚") .. " " end
  table.insert(out, block("BrCard", icon .. clean(name) .. (vim.bo.modified and " ●" or "")))

  local git = vim.b.gitsigns_status_dict
  if git and git.head and git.head ~= "" then
    local text = "󰘬 " .. clean(git.head)
    if (git.added or 0) > 0 then text = text .. " +" .. git.added end
    if (git.changed or 0) > 0 then text = text .. " ~" .. git.changed end
    if (git.removed or 0) > 0 then text = text .. " -" .. git.removed end
    table.insert(out, "%<%#BrDim#" .. text .. " ")
  end

  table.insert(out, "%=")

  local count = vim.diagnostic.count(0)
  if count[1] then table.insert(out, "%#BrError#󰅚 " .. count[1] .. " ") end
  if count[2] then table.insert(out, "%#BrWarn#󰀪 " .. count[2] .. " ") end

  if vim.o.columns > 90 then
    local clients = vim.lsp.get_clients { bufnr = 0 }
    if #clients > 0 then table.insert(out, "%#BrDim# " .. clients[1].name .. " ") end
    table.insert(out, block("BrLavender", "󰉋 " .. clean(vim.fn.fnamemodify(vim.fn.getcwd(), ":t"))))
  end
  table.insert(out, block("BrMint", "%l:%c  %p%%"))
  return table.concat(out)
end

function M.setup()
  vim.o.statusline = "%!v:lua.require'brutal.statusline'.render()"
  vim.api.nvim_create_autocmd({ "ModeChanged", "DiagnosticChanged", "LspAttach" }, {
    callback = vim.schedule_wrap(function() vim.cmd "redrawstatus" end),
  })
end

return M
