local M = {}

local home = vim.env.HOME
local data = home .. "/.config/quickshell/data"
local cache = home .. "/.cache/quickshell"
local term_dir = home .. "/.config/alacritty"

local fallback = {
  surface = "#19120c", surface_container = "#261e18", surface_variant = "#51443b",
  on_surface = "#efe0d6", outline = "#9e8e82", base = "#efe0d6", container = "#d6c3b6",
  ink = "#19120c", peach = "#e6bda2", rose = "#ffb4ab", mint = "#a2bfe6",
  lavender = "#dca17a", yellow = "#7aa3dc",
}

-- Color math
local function rgb(h)
  return tonumber(h:sub(2, 3), 16) / 255, tonumber(h:sub(4, 5), 16) / 255, tonumber(h:sub(6, 7), 16) / 255
end

local function hex(r, g, b)
  local function c(v) return math.floor(math.max(0, math.min(1, v)) * 255 + 0.5) end
  return string.format("#%02x%02x%02x", c(r), c(g), c(b))
end

local function mix(a, b, k)
  local r, g, bl = rgb(a)
  local x, y, z = rgb(b)
  return hex(r + (x - r) * k, g + (y - g) * k, bl + (z - bl) * k)
end

local function to_hsl(h)
  local r, g, b = rgb(h)
  local mx, mn = math.max(r, g, b), math.min(r, g, b)
  local l = (mx + mn) / 2
  if mx == mn then return 0, 0, l end
  local d = mx - mn
  local s = l > 0.5 and d / (2 - mx - mn) or d / (mx + mn)
  local hue
  if mx == r then hue = (g - b) / d + (g < b and 6 or 0)
  elseif mx == g then hue = (b - r) / d + 2
  else hue = (r - g) / d + 4 end
  return hue / 6, s, l
end

local function from_hsl(h, s, l)
  if s == 0 then return hex(l, l, l) end
  local q = l < 0.5 and l * (1 + s) or l + s - l * s
  local p = 2 * l - q
  local function f(t)
    t = t % 1
    if t < 1 / 6 then return p + (q - p) * 6 * t end
    if t < 1 / 2 then return q end
    if t < 2 / 3 then return p + (q - p) * (2 / 3 - t) * 6 end
    return p
  end
  return hex(f(h + 1 / 3), f(h), f(h - 1 / 3))
end

local function pop(c)
  local h, s, l = to_hsl(c)
  return from_hsl(h, math.min(0.85, s * 1.15 + 0.05), math.min(0.78, math.max(0.68, l)))
end

local function deep(c, l, s)
  local h = to_hsl(c)
  return from_hsl(h, s or 0.52, l)
end

-- Sources
local function read(path)
  local f = io.open(path, "r")
  if not f then return nil end
  local s = f:read "*a"
  f:close()
  return s
end

function M.palette()
  local ok, raw = pcall(vim.json.decode, read(data .. "/colors.json") or "")
  local p = vim.tbl_extend("force", fallback, ok and raw or {})
  local dark = vim.trim(read(cache .. "/theme_mode") or "light") == "dark"
  local c = { dark = dark }
  if dark then
    local function tone(v, k, l)
      local h, s = to_hsl(v)
      return from_hsl(h, s * k, l)
    end
    local tb = (read(term_dir .. "/colors.toml") or ""):match "%[colors%.primary%]%s*background%s*=%s*['\"](#%x%x%x%x%x%x)"
    c.bg = tb or tone(p.surface_container, 0.35, 0.11)
    c.panel = tb and mix(tb, "#ffffff", 0.04) or tone(p.surface_container, 0.35, 0.145)
    c.card = tone(p.surface_variant, 0.4, 0.2)
    c.ink = p.on_surface
    c.dim = mix(p.on_surface, c.bg, 0.45)
    c.line = "#050403"
    c.edge = tone(p.surface_variant, 0.45, 0.31)
    c.on = p.ink
    for _, k in ipairs { "peach", "rose", "mint", "lavender", "yellow" } do c[k] = pop(p[k]) end
    c.syn = { red = c.rose, a = c.peach, b = c.mint, c = c.lavender, d = pop(p.yellow) }
  else
    c.bg = mix(p.base, "#ffffff", 0.55)
    c.panel = p.base
    c.card = mix(p.base, p.container, 0.6)
    c.ink = p.ink
    c.dim = mix(p.ink, c.bg, 0.45)
    c.line = p.ink
    c.edge = p.ink
    c.on = p.ink
    for _, k in ipairs { "peach", "rose", "mint", "lavender", "yellow" } do c[k] = p[k] end
    c.syn = { red = deep(p.rose, 0.37), a = deep(p.peach, 0.36), b = deep(p.mint, 0.36), c = deep(p.lavender, 0.27), d = deep(p.yellow, 0.27) }
  end
  c.select = mix(c.bg, c.peach, dark and 0.28 or 0.75)
  c.cursorline = mix(c.bg, c.peach, dark and 0.1 or 0.22)
  return c
end

-- Highlights
local function groups(c)
  local s = c.syn
  local chip = function(fill) return { fg = c.on, bg = fill, bold = true } end
  local g = {
    Normal = { fg = c.ink, bg = c.bg }, NormalNC = { fg = c.ink, bg = c.bg },
    NormalFloat = { fg = c.ink, bg = c.bg }, FloatBorder = { fg = c.dim, bg = c.bg },
    FloatTitle = chip(c.peach), FloatFooter = { fg = c.dim, bg = c.bg },
    Cursor = { fg = c.on, bg = c.peach }, CursorLine = { bg = c.cursorline }, CursorColumn = { bg = c.cursorline },
    ColorColumn = { bg = c.cursorline }, LineNr = { fg = c.dim }, CursorLineNr = { fg = s.a, bg = c.cursorline, bold = true },
    SignColumn = { bg = c.bg }, FoldColumn = { fg = c.dim }, Folded = { fg = c.ink, bg = c.card, italic = true },
    WinSeparator = { fg = mix(c.dim, c.bg, 0.5), bg = c.bg }, EndOfBuffer = { fg = c.bg },
    Visual = { bg = c.select }, Search = chip(c.mint), IncSearch = chip(c.rose), CurSearch = chip(c.rose),
    Substitute = chip(c.rose), MatchParen = chip(c.lavender),
    Pmenu = { fg = c.ink, bg = c.bg }, PmenuSel = chip(c.peach), PmenuSbar = { bg = c.card },
    PmenuThumb = { bg = c.edge }, PmenuBorder = { fg = c.dim, bg = c.bg },
    PmenuKind = { fg = s.a, bg = c.bg }, PmenuExtra = { fg = c.dim, bg = c.bg },
    StatusLine = { fg = c.ink, bg = c.bg }, StatusLineNC = { fg = c.dim, bg = c.bg },
    TabLine = { fg = c.dim, bg = c.bg }, TabLineFill = { bg = c.bg }, TabLineSel = chip(c.peach),
    WinBar = { fg = c.ink, bg = c.bg }, WinBarNC = { fg = c.dim, bg = c.bg },
    ModeMsg = { fg = c.ink, bold = true }, MoreMsg = { fg = s.b, bold = true }, Question = { fg = s.b, bold = true },
    ErrorMsg = { fg = s.red, bold = true }, WarningMsg = { fg = s.a, bold = true },
    Title = { fg = s.a, bold = true }, Directory = { fg = s.b, bold = true },
    NonText = { fg = mix(c.dim, c.bg, 0.5) }, Whitespace = { fg = mix(c.dim, c.bg, 0.6) }, SpecialKey = { fg = c.dim },
    QuickFixLine = { bg = c.select, bold = true },

    Comment = { fg = c.dim, italic = true }, Constant = { fg = s.d }, String = { fg = s.b },
    Character = { fg = s.b }, Number = { fg = s.d, bold = true }, Boolean = { fg = s.d, bold = true },
    Identifier = { fg = c.ink }, Function = { fg = s.a, bold = true }, Statement = { fg = s.red, bold = true },
    Keyword = { fg = s.red, bold = true }, Operator = { fg = mix(c.ink, c.bg, 0.2) },
    PreProc = { fg = s.c }, Type = { fg = s.c, bold = true }, Special = { fg = s.a },
    Delimiter = { fg = mix(c.ink, c.bg, 0.25) }, Underlined = { underline = true },
    Todo = chip(c.mint), Error = { fg = s.red },
    ["@variable"] = { fg = c.ink }, ["@variable.builtin"] = { fg = s.red, italic = true },
    ["@variable.parameter"] = { fg = c.ink, italic = true }, ["@variable.member"] = { fg = s.c },
    ["@property"] = { fg = s.c }, ["@constructor"] = { fg = s.c, bold = true },
    ["@tag"] = { fg = s.red }, ["@tag.attribute"] = { fg = s.c }, ["@tag.delimiter"] = { fg = c.dim },
    ["@markup.heading"] = { fg = s.a, bold = true }, ["@markup.raw"] = { fg = s.b },
    ["@markup.link"] = { fg = s.c, underline = true }, ["@markup.strong"] = { bold = true },
    ["@markup.italic"] = { italic = true },

    DiagnosticError = { fg = s.red }, DiagnosticWarn = { fg = s.a }, DiagnosticInfo = { fg = s.b },
    DiagnosticHint = { fg = s.c }, DiagnosticOk = { fg = s.b },
    DiagnosticUnderlineError = { undercurl = true, sp = s.red }, DiagnosticUnderlineWarn = { undercurl = true, sp = s.a },
    DiagnosticUnderlineInfo = { undercurl = true, sp = s.b }, DiagnosticUnderlineHint = { undercurl = true, sp = s.c },

    DiffAdd = { bg = mix(c.bg, c.mint, c.dark and 0.2 or 0.55) }, DiffChange = { bg = mix(c.bg, c.peach, c.dark and 0.15 or 0.4) },
    DiffDelete = { bg = mix(c.bg, c.rose, c.dark and 0.2 or 0.55) }, DiffText = { bg = mix(c.bg, c.peach, c.dark and 0.35 or 0.8), bold = true },
    Added = { fg = s.b }, Changed = { fg = s.a }, Removed = { fg = s.red },
    GitSignsAdd = { fg = s.b }, GitSignsChange = { fg = s.a }, GitSignsDelete = { fg = s.red },

    TelescopeNormal = { fg = c.ink, bg = c.bg }, TelescopeBorder = { fg = c.dim, bg = c.bg },
    TelescopePromptNormal = { fg = c.ink, bg = c.bg }, TelescopePromptBorder = { fg = c.dim, bg = c.bg },
    TelescopePromptTitle = chip(c.peach), TelescopeResultsTitle = chip(c.mint), TelescopePreviewTitle = chip(c.lavender),
    TelescopeSelection = chip(c.peach), TelescopeSelectionCaret = chip(c.peach),
    TelescopeMatching = { fg = s.red, bold = true, underline = true }, TelescopePromptPrefix = { fg = s.a, bold = true },

    NvimTreeNormal = { fg = c.ink, bg = c.panel }, NvimTreeNormalNC = { fg = c.ink, bg = c.panel },
    NvimTreeEndOfBuffer = { fg = c.panel }, NvimTreeWinSeparator = { fg = c.panel, bg = c.panel },
    NvimTreeRootFolder = chip(c.peach), NvimTreeCursorLine = { bg = c.select, bold = true },
    NvimTreeFolderName = { fg = c.ink }, NvimTreeOpenedFolderName = { fg = c.ink, bold = true },
    NvimTreeFolderIcon = { fg = s.a }, NvimTreeIndentMarker = { fg = mix(c.dim, c.panel, 0.4) },
    NvimTreeGitDirtyIcon = { fg = s.a }, NvimTreeGitNewIcon = { fg = s.b }, NvimTreeSpecialFile = { fg = s.c, underline = true },

    WhichKey = { fg = s.a, bold = true }, WhichKeyDesc = { fg = c.ink }, WhichKeyGroup = { fg = s.b, bold = true },
    WhichKeyNormal = { bg = c.bg }, WhichKeyBorder = { fg = c.dim, bg = c.bg }, WhichKeyTitle = chip(c.peach),

    CmpItemAbbr = { fg = c.ink }, CmpItemAbbrMatch = { fg = s.red, bold = true },
    CmpItemAbbrMatchFuzzy = { fg = s.red }, CmpItemKind = { fg = s.a }, CmpItemMenu = { fg = c.dim },

    IblIndent = { fg = mix(c.dim, c.bg, 0.7) }, IblScope = { fg = s.a },

    LazyH1 = chip(c.peach), LazyButton = { fg = c.ink, bg = c.card }, LazyButtonActive = chip(c.mint),
    MasonHeader = chip(c.peach), MasonHighlightBlockBold = chip(c.mint), MasonMutedBlock = { fg = c.ink, bg = c.card },

    BrBar = { fg = c.ink, bg = c.bg }, BrDim = { fg = c.dim, bg = c.bg },
    BrCard = chip(c.card), BrTab = { fg = c.dim, bg = c.card },
    BrPeach = chip(c.peach), BrRose = chip(c.rose), BrMint = chip(c.mint),
    BrLavender = chip(c.lavender), BrYellow = chip(c.dark and c.syn.d or c.yellow),
    BrError = { fg = s.red, bg = c.bg, bold = true }, BrWarn = { fg = s.a, bg = c.bg, bold = true },
    BrLogo = { fg = s.a, bold = true }, BrKey = chip(c.peach), BrText = { fg = c.ink, bold = true }, BrFaint = { fg = c.dim },
  }
  if c.dark then
    g.BrCard = { fg = c.ink, bg = c.card, bold = true }
  end
  for _, k in ipairs { "BrCard", "BrTab", "BrPeach", "BrRose", "BrMint", "BrLavender", "BrYellow" } do
    g[k .. "Cap"] = { fg = g[k].bg, bg = c.bg }
  end
  return g
end

function M.load()
  vim.cmd "highlight clear"
  local c = M.palette()
  vim.o.background = c.dark and "dark" or "light"
  vim.g.colors_name = "brutal"
  for name, spec in pairs(groups(c)) do
    vim.api.nvim_set_hl(0, name, spec)
  end
  local term = { c.dark and c.panel or c.ink, c.syn.red, c.syn.b, c.syn.d, c.syn.c, c.syn.a, c.syn.c, c.ink }
  for i = 0, 15 do vim.g["terminal_color_" .. i] = term[(i % 8) + 1] end
end

-- Live reload
local watchers, last = {}, nil

function M.watch()
  last = vim.inspect(M.palette())
  local timer = vim.uv.new_timer()
  local function refresh()
    timer:stop()
    timer:start(350, 0, vim.schedule_wrap(function()
      local now = vim.inspect(M.palette())
      if now == last then return end
      last = now
      vim.cmd.colorscheme "brutal"
      vim.cmd "redraw!"
    end))
  end
  for dir, file in pairs { [data] = "colors.json", [cache] = "theme_mode", [term_dir] = "colors.toml" } do
    local w = vim.uv.new_fs_event()
    if w and w:start(dir, {}, function(_, name) if name == file then refresh() end end) then
      table.insert(watchers, w)
    end
  end
  vim.api.nvim_create_autocmd("FocusGained", { callback = refresh })
end

return M
