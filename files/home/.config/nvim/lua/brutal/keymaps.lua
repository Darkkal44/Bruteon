local function map(mode, lhs, rhs, desc, opts)
  vim.keymap.set(mode, lhs, rhs, vim.tbl_extend("force", { desc = desc, silent = true }, opts or {}))
end

local term = require "brutal.terminal"
local tabs = require "brutal.tabline"

-- General
map("n", ";", ":", "Command mode", { silent = false })
map("i", "jk", "<Esc>", "Escape")
map("n", "<C-a>", "ggVG", "Select all")
map("n", "<C-s>", "<cmd>write<cr>", "Save")
map("n", "<C-c>", "<cmd>%y+<cr>", "Copy file")
map("n", "<Esc>", "<cmd>nohlsearch<cr>", "Clear search")
map("n", "<leader>n", "<cmd>set number!<cr>", "Line numbers")
map("n", "<leader>rn", "<cmd>set relativenumber!<cr>", "Relative numbers")
map("n", "<leader>/", "gcc", "Comment", { remap = true })
map("v", "<leader>/", "gc", "Comment", { remap = true })

-- Motion
map("i", "<C-b>", "<Esc>^i", "Line start")
map("i", "<C-e>", "<End>", "Line end")
map("i", "<C-h>", "<Left>", "Left")
map("i", "<C-l>", "<Right>", "Right")
map("i", "<C-j>", "<Down>", "Down")
map("i", "<C-k>", "<Up>", "Up")
map("n", "<C-h>", "<C-w>h", "Window left")
map("n", "<C-l>", "<C-w>l", "Window right")
map("n", "<C-j>", "<C-w>j", "Window down")
map("n", "<C-k>", "<C-w>k", "Window up")

-- Buffers
map("n", "<Tab>", function() tabs.cycle(1) end, "Next buffer")
map("n", "<S-Tab>", function() tabs.cycle(-1) end, "Previous buffer")
map("n", "<leader>x", function() tabs.close() end, "Close buffer")
map("n", "<leader>b", "<cmd>enew<cr>", "New buffer")

-- Files
map("n", "<C-n>", "<cmd>NvimTreeToggle<cr>", "Toggle tree")
map("n", "<leader>e", "<cmd>NvimTreeFocus<cr>", "Focus tree")
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", "Find files")
map("n", "<leader>fa", "<cmd>Telescope find_files hidden=true no_ignore=true<cr>", "Find all files")
map("n", "<leader>fw", function()
  if vim.fn.executable "rg" == 0 then return vim.notify("Install ripgrep to search in files", vim.log.levels.WARN) end
  vim.cmd "Telescope live_grep"
end, "Grep")
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", "Buffers")
map("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>", "Recent files")
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", "Help")
map("n", "<leader>ma", "<cmd>Telescope marks<cr>", "Marks")
map("n", "<leader>fz", "<cmd>Telescope current_buffer_fuzzy_find<cr>", "Search buffer")
map("n", "<leader>fk", "<cmd>Telescope keymaps<cr>", "Keymaps")
map({ "n", "x" }, "<leader>fm", function() require("conform").format { lsp_format = "fallback" } end, "Format")

-- Git
map("n", "<leader>cm", "<cmd>Telescope git_commits<cr>", "Git commits")
map("n", "<leader>gt", "<cmd>Telescope git_status<cr>", "Git status")

-- Code
map("n", "<leader>ds", vim.diagnostic.setloclist, "Diagnostics list")
map("n", "<leader>ca", vim.lsp.buf.code_action, "Code action")
map("n", "<leader>ra", vim.lsp.buf.rename, "Rename")

-- Terminal
map("n", "<leader>h", function() term.new "bottom" end, "New horizontal terminal")
map("n", "<leader>v", function() term.new "side" end, "New vertical terminal")
map("n", "<leader>pt", term.pick, "Pick hidden terminal")
map({ "n", "t" }, "<A-i>", function() term.toggle "float" end, "Floating terminal")
map({ "n", "t" }, "<A-h>", function() term.toggle "bottom" end, "Bottom terminal")
map({ "n", "t" }, "<A-v>", function() term.toggle "side" end, "Side terminal")
map("t", "<C-x>", "<C-\\><C-n>", "Leave terminal mode")

map("n", "<leader>ch", "<cmd>WhichKey<cr>", "Cheatsheet")
map("n", "<leader>wK", "<cmd>WhichKey<cr>", "All keymaps")
map("n", "<leader>wk", function() vim.cmd("WhichKey " .. vim.fn.input "WhichKey: ") end, "Keymap lookup")
