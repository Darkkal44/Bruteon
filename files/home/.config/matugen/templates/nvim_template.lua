local M = {}

-- Base 30
M.base_30 = {
  white            = '{{colors.surface.default.hex}}',
  darker_black     = '{{colors.on_surface.default.hex}}',
  black            = '{{colors.on_surface.default.hex}}',
  black2           = '{{colors.on_surface.default.hex}}',
  one_bg           = '{{colors.on_surface.default.hex}}',
  one_bg2          = '{{colors.outline_variant.default.hex}}',
  one_bg3          = '{{colors.outline_variant.default.hex}}',
  grey             = '{{colors.outline.default.hex}}',
  grey_fg          = '{{colors.outline.default.hex}}',
  grey_fg2         = '{{colors.outline_variant.default.hex}}',
  light_grey       = '{{colors.outline.default.hex}}',
  red              = '{{colors.error_container.default.hex}}',
  baby_pink        = '{{colors.on_error.default.hex}}',
  pink             = '{{colors.error.default.hex}}',
  line             = '{{colors.outline_variant.default.hex}}',
  green            = '{{colors.tertiary_container.default.hex}}',
  vibrant_green    = '{{colors.on_tertiary.default.hex}}',
  nord_blue        = '{{colors.primary_container.default.hex}}',
  blue             = '{{colors.on_primary.default.hex}}',
  yellow           = '{{colors.secondary_container.default.hex}}',
  sun              = '{{colors.on_secondary.default.hex}}',
  purple           = '{{colors.primary_container.default.hex}}',
  dark_purple      = '{{colors.secondary_container.default.hex}}',
  teal             = '{{colors.tertiary_container.default.hex}}',
  orange           = '{{colors.secondary_container.default.hex}}',
  cyan             = '{{colors.on_tertiary.default.hex}}',
  statusline_bg    = '{{colors.on_surface.default.hex}}',
  lightbg          = '{{colors.on_surface.default.hex}}',
  pmenu_bg         = '{{colors.on_surface.default.hex}}',
  folder_bg        = '{{colors.primary_container.default.hex}}',
}

-- Base 16
M.base_16 = {
  base00 = '{{colors.on_surface.default.hex}}',
  base01 = '{{colors.on_surface.default.hex}}',
  base02 = '{{colors.on_secondary_container.default.hex}}',
  base03 = '{{colors.outline.default.hex}}',
  base04 = '{{colors.outline_variant.default.hex}}',
  base05 = '{{colors.surface.default.hex}}',
  base06 = '{{colors.surface.default.hex}}',
  base07 = '{{colors.inverse_surface.default.hex}}',
  base08 = '{{colors.error_container.default.hex}}',
  base09 = '{{colors.on_secondary.default.hex}}',
  base0A = '{{colors.secondary_container.default.hex}}',
  base0B = '{{colors.tertiary_container.default.hex}}',
  base0C = '{{colors.on_tertiary.default.hex}}',
  base0D = '{{colors.primary_container.default.hex}}',
  base0E = '{{colors.on_primary.default.hex}}',
  base0F = '{{colors.on_error.default.hex}}',
}

M.type = "light"

-- Highlights
M.polish_hl = {
  defaults = {
    Normal       = { fg = '{{colors.surface.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    NormalNC     = { fg = '{{colors.surface.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    CursorLine   = { bg = '{{colors.on_primary_container.default.hex}}' },
    CursorLineNr = { fg = '{{colors.primary_container.default.hex}}', bold = true },
    LineNr       = { fg = '{{colors.outline.default.hex}}' },
    WinSeparator = { fg = '{{colors.outline_variant.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    FloatBorder  = { fg = '{{colors.outline_variant.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    NormalFloat  = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.surface.default.hex}}' },
    Visual       = { bg = '{{colors.on_secondary_container.default.hex}}', fg = '{{colors.surface.default.hex}}' },
    Pmenu        = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.surface.default.hex}}' },
    PmenuSel     = { bg = '{{colors.primary_container.default.hex}}', fg = '{{colors.on_primary_container.default.hex}}', bold = true },
    PmenuSbar    = { bg = '{{colors.on_surface.default.hex}}' },
    PmenuThumb   = { bg = '{{colors.outline.default.hex}}' },
  },

  statusline = {
    StatusLine   = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.surface.default.hex}}' },
    StatusLineNC = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.outline.default.hex}}' },
    ST_EmptySpace    = { fg = '{{colors.on_surface.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_EmptySpace    = { fg = '{{colors.on_surface.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },

    -- Modes
    St_NormalMode    = { bg = '{{colors.error_container.default.hex}}',    fg = '{{colors.on_error_container.default.hex}}', bold = true },
    St_NormalModeSep = { fg = '{{colors.error_container.default.hex}}',    bg = '{{colors.on_surface.default.hex}}' },
    St_InsertMode    = { bg = '{{colors.tertiary_container.default.hex}}', fg = '{{colors.on_tertiary_container.default.hex}}', bold = true },
    St_InsertModeSep = { fg = '{{colors.tertiary_container.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_VisualMode    = { bg = '{{colors.secondary_container.default.hex}}',fg = '{{colors.on_secondary_container.default.hex}}', bold = true },
    St_VisualModeSep = { fg = '{{colors.secondary_container.default.hex}}',bg = '{{colors.on_surface.default.hex}}' },
    St_CommandMode   = { bg = '{{colors.primary_container.default.hex}}',  fg = '{{colors.on_primary_container.default.hex}}', bold = true },
    St_CommandModeSep = { fg = '{{colors.primary_container.default.hex}}',  bg = '{{colors.on_surface.default.hex}}' },
    St_TerminalMode  = { bg = '{{colors.tertiary_container.default.hex}}', fg = '{{colors.on_tertiary_container.default.hex}}', bold = true },
    St_TerminalModeSep = { fg = '{{colors.tertiary_container.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_ReplaceMode   = { bg = '{{colors.error_container.default.hex}}',    fg = '{{colors.on_error_container.default.hex}}', bold = true },
    St_ReplaceModeSep = { fg = '{{colors.error_container.default.hex}}',   bg = '{{colors.on_surface.default.hex}}' },
    St_SelectMode    = { bg = '{{colors.secondary_container.default.hex}}',fg = '{{colors.on_secondary_container.default.hex}}', bold = true },
    St_SelectModeSep = { fg = '{{colors.secondary_container.default.hex}}',bg = '{{colors.on_surface.default.hex}}' },

    -- File
    St_file     = { bg = '{{colors.on_primary_container.default.hex}}', fg = '{{colors.surface.default.hex}}', bold = true },
    St_file_sep = { fg = '{{colors.on_primary_container.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_file_bg  = { bg = '{{colors.on_primary_container.default.hex}}', fg = '{{colors.surface.default.hex}}' },
    St_file_txt = { bg = '{{colors.on_primary_container.default.hex}}', fg = '{{colors.surface.default.hex}}', bold = true },

    -- CWD
    St_cwd_icon = { fg = '{{colors.on_primary_container.default.hex}}', bg = '{{colors.primary_container.default.hex}}' },
    St_cwd_text = { fg = '{{colors.surface.default.hex}}',                bg = '{{colors.on_secondary_container.default.hex}}', bold = true },
    St_cwd_sep  = { fg = '{{colors.primary_container.default.hex}}',       bg = '{{colors.on_secondary_container.default.hex}}' },
    St_pos_sep  = { fg = '{{colors.tertiary_container.default.hex}}',      bg = '{{colors.on_tertiary_container.default.hex}}' },
    St_pos_icon = { fg = '{{colors.on_tertiary_container.default.hex}}',   bg = '{{colors.tertiary_container.default.hex}}' },
    St_pos_text = { fg = '{{colors.surface.default.hex}}',                bg = '{{colors.on_tertiary_container.default.hex}}', bold = true },

    -- LSP
    St_LspStatus      = { fg = '{{colors.surface.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_LspStatus_icon = { fg = '{{colors.tertiary_container.default.hex}}', bg = '{{colors.on_surface.default.hex}}' },
    St_LspHints       = { fg = '{{colors.primary_container.default.hex}}',  bg = '{{colors.on_surface.default.hex}}' },
    St_LspInfo        = { fg = '{{colors.secondary_container.default.hex}}',bg = '{{colors.on_surface.default.hex}}' },
    St_LspWarn        = { fg = '{{colors.secondary_container.default.hex}}',bg = '{{colors.on_surface.default.hex}}' },
    St_LspError       = { fg = '{{colors.error_container.default.hex}}',    bg = '{{colors.on_surface.default.hex}}' },
  },

  tbline = {
    TbLineBufOn  = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.surface.default.hex}}', bold = true },
    TbLineBufOff = { bg = '{{colors.on_surface.default.hex}}', fg = '{{colors.outline.default.hex}}' },
  },
}

M = require("base46").override_theme(M, "bruteon")

return M
