return {
  { "nvim-tree/nvim-web-devicons", lazy = true },

  -- Explorer
  {
    "nvim-tree/nvim-tree.lua",
    cmd = { "NvimTreeToggle", "NvimTreeFocus", "NvimTreeOpen", "NvimTreeFindFile" },
    opts = {
      hijack_cursor = true,
      sync_root_with_cwd = true,
      update_focused_file = { enable = true },
      view = { width = 30 },
      renderer = {
        root_folder_label = function(p) return " " .. vim.fn.fnamemodify(p, ":t"):upper() .. " " end,
        indent_markers = { enable = true },
        highlight_git = "name",
      },
    },
  },

  -- Finder
  {
    "nvim-telescope/telescope.nvim",
    cmd = "Telescope",
    dependencies = { "nvim-lua/plenary.nvim" },
    config = function()
      require("telescope").setup {
        defaults = {
          prompt_prefix = "  ",
          selection_caret = "  ",
          entry_prefix = "  ",
          sorting_strategy = "ascending",
          layout_config = { horizontal = { prompt_position = "top", preview_width = 0.55 }, width = 0.9, height = 0.82 },
          borderchars = { "─", "│", "─", "│", "╭", "╮", "╯", "╰" },
        },
      }
    end,
  },

  -- Keys
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    cmd = "WhichKey",
    opts = {
      win = { border = "rounded" },
      spec = {
        { "<leader>f", group = "find" },
        { "<leader>c", group = "code" },
        { "<leader>g", group = "git" },
        { "<leader>r", group = "rename" },
        { "<leader>w", group = "workspace" },
      },
    },
  },

  -- Guides
  {
    "lukas-reineke/indent-blankline.nvim",
    main = "ibl",
    event = { "BufReadPost", "BufNewFile" },
    opts = {
      indent = { char = "│", highlight = "IblIndent" },
      scope = { char = "│", highlight = "IblScope", show_start = false, show_end = false },
      exclude = { filetypes = { "brutaldash" } },
    },
  },

  { "vyfor/cord.nvim", event = "VeryLazy", opts = {} },
}
