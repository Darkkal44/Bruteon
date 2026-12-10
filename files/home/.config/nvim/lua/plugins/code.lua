return {
  -- Syntax
  { "nvim-treesitter/nvim-treesitter", branch = "main", lazy = false, opts = {} },

  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = { signs = { add = { text = "▎" }, change = { text = "▎" }, delete = { text = "▁" } } },
  },

  { "windwp/nvim-autopairs", event = "InsertEnter", opts = { check_ts = false } },

  {
    "stevearc/conform.nvim",
    cmd = "ConformInfo",
    opts = { formatters_by_ft = { lua = { "stylua" } } },
  },

  { "mason-org/mason.nvim", cmd = { "Mason", "MasonInstall" }, opts = { ui = { border = "rounded" } } },

  -- Servers
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = { "hrsh7th/cmp-nvim-lsp" },
    config = function()
      vim.env.PATH = vim.fn.stdpath "data" .. "/mason/bin:" .. vim.env.PATH
      vim.lsp.config("*", { capabilities = require("cmp_nvim_lsp").default_capabilities() })
      vim.lsp.config("lua_ls", { settings = { Lua = { diagnostics = { globals = { "vim" } } } } })
      vim.lsp.config("qmlls", { cmd = { "/usr/lib/qt6/bin/qmlls" } })
      local servers = {
        lua_ls = "lua-language-server", cssls = "vscode-css-language-server", html = "vscode-html-language-server",
        jsonls = "vscode-json-language-server", pyright = "pyright-langserver", ts_ls = "typescript-language-server",
        bashls = "bash-language-server", clangd = "clangd", rust_analyzer = "rust-analyzer", gopls = "gopls",
        qmlls = "/usr/lib/qt6/bin/qmlls",
      }
      for name, bin in pairs(servers) do
        if vim.fn.executable(bin) == 1 then vim.lsp.enable(name) end
      end
      vim.api.nvim_create_autocmd("LspAttach", {
        callback = function(a)
          local function map(lhs, rhs, desc) vim.keymap.set("n", lhs, rhs, { buffer = a.buf, desc = desc }) end
          map("gd", vim.lsp.buf.definition, "Definition")
          map("gD", vim.lsp.buf.declaration, "Declaration")
          map("<leader>D", vim.lsp.buf.type_definition, "Type definition")
          map("<leader>wa", vim.lsp.buf.add_workspace_folder, "Add workspace folder")
          map("<leader>wr", vim.lsp.buf.remove_workspace_folder, "Remove workspace folder")
          map("<leader>wl", function() vim.print(vim.lsp.buf.list_workspace_folders()) end, "List workspace folders")
        end,
      })
    end,
  },

  -- Completion
  {
    "hrsh7th/nvim-cmp",
    event = "InsertEnter",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-buffer",
      "hrsh7th/cmp-nvim-lua",
      { url = "https://codeberg.org/FelipeLema/cmp-async-path.git", name = "cmp-async-path" },
      "saadparwaiz1/cmp_luasnip",
      { "L3MON4D3/LuaSnip", dependencies = "rafamadriz/friendly-snippets" },
      "windwp/nvim-autopairs",
    },
    config = function()
      local cmp, snip = require "cmp", require "luasnip"
      require("luasnip.loaders.from_vscode").lazy_load()
      local window = cmp.config.window.bordered { border = "rounded", winhighlight = "Normal:Pmenu,FloatBorder:PmenuBorder,CursorLine:PmenuSel,Search:None" }
      cmp.setup {
        snippet = { expand = function(a) snip.lsp_expand(a.body) end },
        window = { completion = window, documentation = window },
        completion = { completeopt = "menu,menuone" },
        mapping = {
          ["<C-p>"] = cmp.mapping.select_prev_item(),
          ["<C-n>"] = cmp.mapping.select_next_item(),
          ["<C-d>"] = cmp.mapping.scroll_docs(-4),
          ["<C-f>"] = cmp.mapping.scroll_docs(4),
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<C-e>"] = cmp.mapping.close(),
          ["<CR>"] = cmp.mapping.confirm { behavior = cmp.ConfirmBehavior.Insert, select = true },
          ["<Tab>"] = cmp.mapping(function(next)
            if cmp.visible() then cmp.select_next_item()
            elseif snip.expand_or_locally_jumpable() then snip.expand_or_jump()
            else next() end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(next)
            if cmp.visible() then cmp.select_prev_item()
            elseif snip.locally_jumpable(-1) then snip.jump(-1)
            else next() end
          end, { "i", "s" }),
        },
        sources = {
          { name = "nvim_lsp" }, { name = "luasnip" }, { name = "buffer" },
          { name = "nvim_lua" }, { name = "async_path" },
        },
      }
      cmp.event:on("confirm_done", require("nvim-autopairs.completion.cmp").on_confirm_done())
    end,
  },
}
