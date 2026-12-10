local M = {}

-- Base 30
M.base_30 = {
  white            = '{{colors.on_surface.default.hex}}',
  darker_black     = '{{colors.surface_container.default.hex}}',
  black            = '{{colors.surface_container.default.hex}}',
  black2           = '{{colors.surface_container.default.hex}}',
  one_bg           = '{{colors.surface_container.default.hex}}',
  one_bg2          = '{{colors.surface_container_highest.default.hex}}',
  one_bg3          = '{{colors.surface_container_highest.default.hex}}',
  grey             = '{{colors.outline.default.hex}}',
  grey_fg          = '{{colors.outline.default.hex}}',
  grey_fg2         = '{{colors.surface_container_highest.default.hex}}',
  light_grey       = '{{colors.outline.default.hex}}',
  red              = '{{colors.error.default.hex}}',
  baby_pink        = '{{colors.error.default.hex}}',
  pink             = '{{colors.error.default.hex}}',
  line             = '{{colors.surface_container_highest.default.hex}}',
  green            = '{{colors.tertiary.default.hex}}',
  vibrant_green    = '{{colors.tertiary_fixed_dim.default.hex}}',
  nord_blue        = '{{colors.primary.default.hex}}',
  blue             = '{{colors.primary_fixed_dim.default.hex}}',
  yellow           = '{{colors.secondary.default.hex}}',
  sun              = '{{colors.secondary_fixed_dim.default.hex}}',
  purple           = '{{colors.primary.default.hex}}',
  dark_purple      = '{{colors.secondary.default.hex}}',
  teal             = '{{colors.tertiary.default.hex}}',
  orange           = '{{colors.secondary.default.hex}}',
  cyan             = '{{colors.tertiary_fixed_dim.default.hex}}',
  statusline_bg    = '{{colors.surface_container.default.hex}}',
  lightbg          = '{{colors.surface_container.default.hex}}',
  pmenu_bg         = '{{colors.surface_container.default.hex}}',
  folder_bg        = '{{colors.primary.default.hex}}',
}

-- Base 16
M.base_16 = {
  base00 = '{{colors.surface_container.default.hex}}',
  base01 = '{{colors.surface_container.default.hex}}',
  base02 = '{{colors.secondary_container.default.hex}}',
  base03 = '{{colors.outline.default.hex}}',
  base04 = '{{colors.surface_container_highest.default.hex}}',
  base05 = '{{colors.on_surface.default.hex}}',
  base06 = '{{colors.on_surface.default.hex}}',
  base07 = '{{colors.surface_container_lowest.default.hex}}',
  base08 = '{{colors.error.default.hex}}',
  base09 = '{{colors.secondary_fixed_dim.default.hex}}',
  base0A = '{{colors.secondary.default.hex}}',
  base0B = '{{colors.tertiary.default.hex}}',
  base0C = '{{colors.tertiary_fixed_dim.default.hex}}',
  base0D = '{{colors.primary.default.hex}}',
  base0E = '{{colors.primary_fixed_dim.default.hex}}',
  base0F = '{{colors.error.default.hex}}',
}

M.type = "dark"

-- Highlights
M.polish_hl = {
  defaults = {
    Normal       = { fg = '{{colors.on_surface.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    NormalNC     = { fg = '{{colors.on_surface.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    CursorLine   = { bg = '{{colors.primary_container.default.hex}}' },
    CursorLineNr = { fg = '{{colors.primary.default.hex}}', bold = true },
    LineNr       = { fg = '{{colors.outline.default.hex}}' },
    WinSeparator = { fg = '{{colors.surface_container_highest.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    FloatBorder  = { fg = '{{colors.surface_container_highest.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    NormalFloat  = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}' },
    Visual       = { bg = '{{colors.secondary_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}' },
    Pmenu        = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}' },
    PmenuSel     = { bg = '{{colors.primary.default.hex}}', fg = '{{colors.primary_container.default.hex}}', bold = true },
    PmenuSbar    = { bg = '{{colors.surface_container.default.hex}}' },
    PmenuThumb   = { bg = '{{colors.outline.default.hex}}' },
  },

  statusline = {
    StatusLine   = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}' },
    StatusLineNC = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.outline.default.hex}}' },
    ST_EmptySpace    = { fg = '{{colors.surface_container.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_EmptySpace    = { fg = '{{colors.surface_container.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },

    -- Modes
    St_NormalMode    = { bg = '{{colors.error.default.hex}}',    fg = '{{colors.error_container.default.hex}}', bold = true },
    St_NormalModeSep = { fg = '{{colors.error.default.hex}}',    bg = '{{colors.surface_container.default.hex}}' },
    St_InsertMode    = { bg = '{{colors.tertiary.default.hex}}', fg = '{{colors.tertiary_container.default.hex}}', bold = true },
    St_InsertModeSep = { fg = '{{colors.tertiary.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_VisualMode    = { bg = '{{colors.secondary.default.hex}}',fg = '{{colors.secondary_container.default.hex}}', bold = true },
    St_VisualModeSep = { fg = '{{colors.secondary.default.hex}}',bg = '{{colors.surface_container.default.hex}}' },
    St_CommandMode   = { bg = '{{colors.primary.default.hex}}',  fg = '{{colors.primary_container.default.hex}}', bold = true },
    St_CommandModeSep = { fg = '{{colors.primary.default.hex}}',  bg = '{{colors.surface_container.default.hex}}' },
    St_TerminalMode  = { bg = '{{colors.tertiary.default.hex}}', fg = '{{colors.tertiary_container.default.hex}}', bold = true },
    St_TerminalModeSep = { fg = '{{colors.tertiary.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_ReplaceMode   = { bg = '{{colors.error.default.hex}}',    fg = '{{colors.error_container.default.hex}}', bold = true },
    St_ReplaceModeSep = { fg = '{{colors.error.default.hex}}',   bg = '{{colors.surface_container.default.hex}}' },
    St_SelectMode    = { bg = '{{colors.secondary.default.hex}}',fg = '{{colors.secondary_container.default.hex}}', bold = true },
    St_SelectModeSep = { fg = '{{colors.secondary.default.hex}}',bg = '{{colors.surface_container.default.hex}}' },

    -- File
    St_file     = { bg = '{{colors.primary_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}', bold = true },
    St_file_sep = { fg = '{{colors.primary_container.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_file_bg  = { bg = '{{colors.primary_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}' },
    St_file_txt = { bg = '{{colors.primary_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}', bold = true },

    -- CWD
    St_cwd_icon = { fg = '{{colors.primary_container.default.hex}}', bg = '{{colors.primary.default.hex}}' },
    St_cwd_text = { fg = '{{colors.on_surface.default.hex}}',                bg = '{{colors.secondary_container.default.hex}}', bold = true },
    St_cwd_sep  = { fg = '{{colors.primary.default.hex}}',       bg = '{{colors.secondary_container.default.hex}}' },
    St_pos_sep  = { fg = '{{colors.tertiary.default.hex}}',      bg = '{{colors.tertiary_container.default.hex}}' },
    St_pos_icon = { fg = '{{colors.tertiary_container.default.hex}}',   bg = '{{colors.tertiary.default.hex}}' },
    St_pos_text = { fg = '{{colors.on_surface.default.hex}}',                bg = '{{colors.tertiary_container.default.hex}}', bold = true },

    -- LSP
    St_LspStatus      = { fg = '{{colors.on_surface.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_LspStatus_icon = { fg = '{{colors.tertiary.default.hex}}', bg = '{{colors.surface_container.default.hex}}' },
    St_LspHints       = { fg = '{{colors.primary.default.hex}}',  bg = '{{colors.surface_container.default.hex}}' },
    St_LspInfo        = { fg = '{{colors.secondary.default.hex}}',bg = '{{colors.surface_container.default.hex}}' },
    St_LspWarn        = { fg = '{{colors.secondary.default.hex}}',bg = '{{colors.surface_container.default.hex}}' },
    St_LspError       = { fg = '{{colors.error.default.hex}}',    bg = '{{colors.surface_container.default.hex}}' },
  },

  tbline = {
    TbLineBufOn  = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.on_surface.default.hex}}', bold = true },
    TbLineBufOff = { bg = '{{colors.surface_container.default.hex}}', fg = '{{colors.outline.default.hex}}' },
  },
}

M = require("base46").override_theme(M, "bruteon")

return M
