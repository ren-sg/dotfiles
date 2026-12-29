-- ~/.config/nvim/lua/config/lazy.lua

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  vim.fn.system({
    "git",
    "clone",
    "--filter=blob:none",
    "https://github.com/folke/lazy.nvim.git",
    "--branch=stable",
    lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

require("lazy").setup({
  -- Colorscheme (must load early)
  -- {
  --   "chriskempson/base16-vim",
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     vim.opt.background = "dark"
  --     local ok = pcall(vim.cmd.colorscheme, "base16-ocean")
  --     if not ok then
  --       vim.cmd.colorscheme("default")
  --     end
  --   end,
  -- },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    lazy = false,
    priority = 1000,
    config = function()
      require("catppuccin").setup({
        flavour = "frappe", -- latte / frappe / macchiato / mocha
        transparent_background = false,

        integrations = {
          nvimtree = true,
          telescope = true,
          lsp_trouble = true,
          gitsigns = true,
          cmp = true,
          render_markdown = true,
          which_key = true,
          treesitter = true,
        },

        highlight_overrides = {
          all = function(colors)
            local mocha = require("catppuccin.palettes").get_palette("mocha")
            local u = require("catppuccin.utils.colors")

            local h1 = mocha.blue
            local h2 = mocha.mauve
            local h3 = mocha.peach
            local h4 = mocha.sky
            local h5 = mocha.pink
            local h6 = mocha.lavender
            local inline_code_bg = u.darken(mocha.surface0, 0.45, mocha.base)

            return {
              -- Тёмный фон Catppuccin Mocha для Markdown-окон (через winhighlight в autocmds.lua)
              MarkdownNormal = { bg = mocha.base, fg = mocha.text },
              MarkdownCursorLine = { bg = u.darken(mocha.surface0, 0.65, mocha.base) },
              MarkdownEndOfBuffer = { bg = mocha.base, fg = mocha.base },

              -- Заголовки: контрастные Mocha-цвета + тёмные баннеры на базе mocha.base
              ["@markup.heading.markdown"] = { style = { "bold" } },
              ["@markup.heading.1.markdown"] = { fg = h1, style = { "bold" } },
              ["@markup.heading.2.markdown"] = { fg = h2, style = { "bold" } },
              ["@markup.heading.3.markdown"] = { fg = h3, style = { "bold" } },
              ["@markup.heading.4.markdown"] = { fg = h4, style = { "bold" } },
              ["@markup.heading.5.markdown"] = { fg = h5, style = { "bold" } },
              ["@markup.heading.6.markdown"] = { fg = h6, style = { "bold" } },

              RenderMarkdownH1 = { fg = h1, style = { "bold" } },
              RenderMarkdownH2 = { fg = h2, style = { "bold" } },
              RenderMarkdownH3 = { fg = h3, style = { "bold" } },
              RenderMarkdownH4 = { fg = h4, style = { "bold" } },
              RenderMarkdownH5 = { fg = h5, style = { "bold" } },
              RenderMarkdownH6 = { fg = h6, style = { "bold" } },

              RenderMarkdownH1Bg = { bg = u.darken(h1, 0.18, mocha.base) },
              RenderMarkdownH2Bg = { bg = u.darken(h2, 0.18, mocha.base) },
              RenderMarkdownH3Bg = { bg = u.darken(h3, 0.15, mocha.base) },
              RenderMarkdownH4Bg = { bg = u.darken(h4, 0.14, mocha.base) },
              RenderMarkdownH5Bg = { bg = u.darken(h5, 0.14, mocha.base) },
              RenderMarkdownH6Bg = { bg = u.darken(h6, 0.14, mocha.base) },

              -- Жирный и курсив
              ["@markup.strong"] = { fg = mocha.yellow, style = { "bold" } },
              ["@markup.italic"] = { fg = mocha.flamingo, style = { "italic" } },

              -- Код: тёмные блоки (mocha.mantle); @markup.raw.markdown_inline — оранжевый без фона
              -- для вложенных ```markdown блоков и raw-режима, а RenderMarkdownCodeInline (priority 140)
              -- рисует приглушённую плашку только в обычном тексте
              ["@markup.raw.markdown_inline"] = { fg = mocha.peach },
              ["@markup.raw.block.markdown"] = { fg = mocha.text },
              RenderMarkdownCode = { bg = mocha.mantle },
              RenderMarkdownCodeBorder = { bg = mocha.mantle, fg = mocha.surface0 },
              RenderMarkdownCodeInline = { fg = mocha.lavender, bg = inline_code_bg },

              -- Ссылки, списки, разделители, цитаты, таблицы
              RenderMarkdownLink = { fg = mocha.blue, style = { "underline" } },
              ["@markup.link.label.markdown_inline"] = { fg = mocha.blue, style = { "underline" } },
              ["@markup.link.url.markdown_inline"] = { fg = mocha.sapphire, style = { "italic", "underline" } },
              RenderMarkdownBullet = { fg = mocha.blue },
              ["@markup.list.markdown"] = { fg = mocha.blue },
              RenderMarkdownDash = { fg = mocha.surface1 },
              RenderMarkdownQuote = { fg = mocha.overlay2 },
              RenderMarkdownTableHead = { fg = mocha.blue, style = { "bold" } },
              RenderMarkdownTableRow = { fg = mocha.overlay1 },

              -- Бейджи статусов в Markdown ([NEW], [MODIFY]/[MODIFIED], [DELETE], [MOVE]/[RENAME])
              MarkdownBadgeNew = { fg = mocha.green, bg = u.darken(mocha.green, 0.18, mocha.base), style = { "bold" } },
              MarkdownBadgeModify = {
                fg = mocha.yellow,
                bg = u.darken(mocha.yellow, 0.18, mocha.base),
                style = { "bold" },
              },
              MarkdownBadgeDelete = { fg = mocha.red, bg = u.darken(mocha.red, 0.20, mocha.base), style = { "bold" } },
              MarkdownBadgeMove = { fg = mocha.sky, bg = u.darken(mocha.sky, 0.18, mocha.base), style = { "bold" } },

              -- Приглушённые diff-подсветки (diffview diff1_inline, gitsigns, vimdiff)
              DiffAdd = { bg = u.darken(colors.green, 0.08, colors.base) },
              DiffDelete = { bg = u.darken(colors.red, 0.10, colors.base) },
              DiffChange = { bg = u.darken(colors.blue, 0.06, colors.base) },
              DiffText = { bg = u.darken(colors.blue, 0.18, colors.base) },
              DiffviewDiffAdd = { bg = u.darken(colors.green, 0.08, colors.base) },
              DiffviewDiffUnifiedAddInline = { bg = u.darken(colors.green, 0.20, colors.base) },
              DiffviewDiffUnifiedDeleteInline = { bg = u.darken(colors.red, 0.22, colors.base) },
            }
          end,
        },
      })

      vim.cmd.colorscheme("catppuccin")
    end,
  },
  -- {
  --   "folke/tokyonight.nvim",
  --   lazy = false,
  --   priority = 1000,
  --   config = function()
  --     require("tokyonight").setup({
  --       -- style = "storm", -- storm / night / moon / day
  --       -- style = "storm", -- storm / night / moon / day
  --       -- style = "storm", -- storm / night / moon / day
  --       style = "moon", -- storm / night / moon / day
  --       transparent = false,
  --       styles = {
  --         comments = { italic = true },
  --         keywords = { italic = false },
  --       },
  --     })
  --
  --     vim.cmd.colorscheme("tokyonight")
  --   end,
  -- },

  -- File tree (replaces NERDTree)
  {
    "nvim-tree/nvim-tree.lua",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = { "NvimTreeToggle", "NvimTreeFindFile" },
    config = function()
      local api = require("nvim-tree.api")
      local project_ignore = require("config.project_ignore")
      local last_has_ignore = project_ignore.has_ignore(vim.fn.getcwd())

      local function sync_ignore_mode(root_dir)
        local current = project_ignore.has_ignore(root_dir or vim.fn.getcwd())
        if current == last_has_ignore then
          return false
        end

        last_has_ignore = current
        local ok, core = pcall(require, "nvim-tree.core")
        if ok then
          local explorer = core.get_explorer()
          if explorer then
            if explorer.filters and explorer.filters.state then
              explorer.filters.state.git_ignored = not current
            end
            if explorer.opts and explorer.opts.filters then
              explorer.opts.filters.git_ignored = not current
            end
          end
        end
        return true
      end

      local function change_root_and_cwd()
        local node = api.tree.get_node_under_cursor()
        if not node then
          return
        end

        local path = node.absolute_path or node.link_to or node.name
        if not path or path == "" then
          return
        end

        if node.type ~= "directory" then
          path = vim.fn.fnamemodify(path, ":h")
        end

        api.tree.change_root(path)
        vim.cmd.cd(vim.fn.fnameescape(path))
        project_ignore.invalidate()
        if sync_ignore_mode(path) then
          api.tree.reload()
        end
        print("root/cwd: " .. path)
      end

      require("nvim-tree").setup({
        view = { width = 40 },
        sync_root_with_cwd = false,
        respect_buf_cwd = false,
        filters = {
          git_ignored = not last_has_ignore,
          dotfiles = false,
          custom = project_ignore.nvim_tree_filter,
        },

        renderer = {
          icons = {
            show = {
              file = true,
              folder = true,
              folder_arrow = true,
              git = true,
            },
          },
        },

        on_attach = function(bufnr)
          local api = require("nvim-tree.api")
          api.config.mappings.default_on_attach(bufnr)

          -- открыть файл + закрыть tree
          vim.keymap.set("n", "<CR>", function()
            api.node.open.edit()
            api.tree.close()
          end, { buffer = bufnr, noremap = true, silent = true, desc = "Open and close tree" })

          vim.keymap.set("n", "C", change_root_and_cwd, {
            buffer = bufnr,
            noremap = true,
            silent = true,
            desc = "Tree: change root and cwd",
          })

          vim.keymap.set("n", "A", function()
            local node = api.tree.get_node_under_cursor()
            if node and node.absolute_path then
              require("config.agy").send_path(node.absolute_path)
            end
          end, {
            buffer = bufnr,
            noremap = true,
            silent = true,
            desc = "Tree: send path to agy",
          })
        end,
      })

      api.events.subscribe(api.events.Event.TreeOpen, function()
        project_ignore.invalidate()
        local ok, core = pcall(require, "nvim-tree.core")
        local root = (ok and core.get_cwd()) or vim.fn.getcwd()
        if sync_ignore_mode(root) then
          api.tree.reload()
        end
      end)

      local ignore_group = vim.api.nvim_create_augroup("nvim_tree_project_ignore", { clear = true })
      vim.api.nvim_create_autocmd("BufWritePost", {
        group = ignore_group,
        pattern = ".ignore",
        callback = function()
          project_ignore.invalidate()
          local ok, core = pcall(require, "nvim-tree.core")
          local root = (ok and core.get_cwd()) or vim.fn.getcwd()
          sync_ignore_mode(root)
          if api.tree.is_visible() then
            api.tree.reload()
          end
        end,
      })
    end,
  },

  -- Statusline (replaces lightline)
  {
    "nvim-lualine/lualine.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    event = "VeryLazy",
    config = function()
      require("lualine").setup({
        options = {
          icons_enabled = true,
          theme = "auto",
          section_separators = "",
          component_separators = "",
          disabled_filetypes = {
            winbar = {
              "NvimTree",
              "aerial",
              "DiffviewFiles",
              "DiffviewFileHistory",
              "lazygit",
              "qf",
              "help",
              "lazy",
              "TelescopePrompt",
            },
          },
        },
        sections = {
          lualine_a = { "mode" },
          lualine_b = { "branch", "diff", "diagnostics" },
          lualine_c = {
            {
              "filename",
              path = 0, -- только имя файла (полный путь от cwd вынесен в winbar)
            },
          },
          lualine_x = { "encoding", "fileformat", "filetype" },
          lualine_y = {
            {
              "progress",
              fmt = function(str)
                return string.format("%s · %dL", str, vim.api.nvim_buf_line_count(0))
              end,
            },
          },
          lualine_z = { "location" },
        },
        winbar = {
          lualine_c = {
            { "filetype", icon_only = true, padding = { left = 1, right = 0 } },
            {
              "filename",
              path = 1,
              shorting_target = 0,
              symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
            },
          },
        },
        inactive_winbar = {
          lualine_c = {
            { "filetype", icon_only = true, colored = false, padding = { left = 1, right = 0 } },
            {
              "filename",
              path = 1,
              shorting_target = 0,
              symbols = { modified = " ●", readonly = " 󰌾", unnamed = "[No Name]" },
            },
          },
        },
      })
    end,
  },

  -- Autopairs (replaces auto-pairs)
  {
    "windwp/nvim-autopairs",
    event = "InsertEnter",
    config = function()
      require("nvim-autopairs").setup()
    end,
  },

  -- Outline (replaces tagbar)
  {
    "stevearc/aerial.nvim",
    cmd = { "AerialToggle", "AerialOpen", "AerialNavOpen" },
    config = function()
      require("aerial").setup({
        backends = { "treesitter", "lsp", "markdown" },
        layout = { min_width = 30 },
      })
    end,
  },

  -- Editing
  { "tpope/vim-commentary", event = "VeryLazy" },
  { "easymotion/vim-easymotion", event = "VeryLazy" },
  { "mg979/vim-visual-multi", event = "VeryLazy" },

  -- UI / misc
  { "myusuf3/numbers.vim", event = "VeryLazy" },

  -- Web / frontend
  { "mattn/emmet-vim", ft = { "html", "css", "javascript", "javascriptreact", "typescriptreact" } },

  -- Formatting
  {
    "stevearc/conform.nvim",
    event = { "BufWritePre" },
    cmd = { "ConformInfo" },
    opts = {
      formatters_by_ft = {
        lua = { "stylua" },

        javascript = { "prettier" },
        javascriptreact = { "prettier" },
        typescript = { "prettier" },
        typescriptreact = { "prettier" },

        json = { "prettier" },
        html = { "prettier" },
        css = { "prettier" },
        scss = { "prettier" },
        markdown = { "prettier" },

        php = { "php_cs_fixer" },

        -- sh = { "shfmt" },
        -- zsh = { "shfmt" },
      },
      formatters = {
        shfmt = {
          prepend_args = { "-i", "4", "-ci", "-sr" },
        },
        php_cs_fixer = {
          command = vim.fn.expand("~/.config/composer/vendor/bin/php-cs-fixer"),
          prepend_args = {
            "--using-cache=no",
            "--allow-unsupported-php-version=yes",
            "--config=" .. vim.fn.expand("~/.config/php-cs-fixer/.php-cs-fixer.php"),
          },
        },
      },

      -- format_on_save = {
      --   lsp_format = "fallback",
      --   timeout_ms = 500,
      -- },
    },
  },

  -- Git
  {
    "lewis6991/gitsigns.nvim",
    event = { "BufReadPre", "BufNewFile" },
    opts = {
      current_line_blame = false,
      current_line_blame_opts = {
        delay = 300,
      },
    },
  },

  {
    "dlyongemallo/diffview-plus.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    cmd = {
      "DiffviewOpen",
      "DiffviewClose",
      "DiffviewFileHistory",
      "DiffviewToggleFiles",
      "DiffviewFocusFiles",
      "DiffviewRefresh",
    },
    opts = {
      enhanced_diff_hl = true,
      view = {
        default = {
          layout = "diff1_inline",
        },
        merge_tool = {
          layout = "diff3_mixed",
        },
        file_history = {
          layout = "diff1_inline",
        },
        cycle_layouts = {
          default = { "diff1_inline", "diff2_vertical", "diff2_horizontal" },
        },
        inline = {
          style = "unified",
          deletion_highlight = "full_width",
          deletion_treesitter = true,
        },
      },
      file_panel = {
        listing_style = "tree",
        tree_options = {
          flatten_dirs = true,
          folder_statuses = "only_folded",
          folder_trailing_slash = false,
        },
        win_config = {
          position = "left",
          width = 34,
        },
      },
      keymaps = {
        view = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
        },
        file_panel = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
        },
        file_history_panel = {
          { "n", "q", "<cmd>DiffviewClose<cr>", { desc = "Close Diffview" } },
        },
      },
    },
    config = function(_, opts)
      require("diffview").setup(opts)
      package.loaded["diffview.scene.views.diff.render"] = require("config.diffview_render")
    end,
  },

  {
    "kdheepak/lazygit.nvim",
    dependencies = { "nvim-lua/plenary.nvim" },
    cmd = {
      "LazyGit",
      "LazyGitConfig",
      "LazyGitCurrentFile",
      "LazyGitFilter",
      "LazyGitFilterCurrentFile",
    },
    init = function()
      vim.g.lazygit_floating_window_scaling_factor = 1.0
      vim.g.lazygit_floating_window_border_chars = "none"

      local dotfiles_root = vim.fn.fnamemodify(vim.fn.resolve(vim.fn.stdpath("config")), ":h")
      local custom_cfg = dotfiles_root .. "/lazygit/config.yml"
      if (vim.uv or vim.loop).fs_stat(custom_cfg) then
        vim.g.lazygit_use_custom_config_file_path = 1
        vim.g.lazygit_config_file_path = custom_cfg
      end
    end,
  },

  -- Tmux
  { "christoomey/vim-tmux-navigator", event = "VeryLazy" },

  -- Zen
  {
    "folke/zen-mode.nvim",
    cmd = "ZenMode",
    config = function()
      require("zen-mode").setup()
    end,
  },

  -- Tree-sitter (парсеры и queries для подсветки блоков кода в Markdown и плагинов)
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    config = function()
      require("nvim-treesitter").setup()

      -- Алиасы языков для fenced-блоков кода в Markdown
      vim.treesitter.language.register("bash", { "sh", "shell", "zsh" })
      vim.treesitter.language.register("javascript", { "js" })
      vim.treesitter.language.register("typescript", { "ts" })
      vim.treesitter.language.register("yaml", { "yml" })
      vim.treesitter.language.register("python", { "py" })
      vim.treesitter.language.register("sql", { "mysql", "mariadb", "sphinxql" })
      vim.treesitter.language.register("ini", { "conf", "dosini" })
      vim.treesitter.language.register("markdown", { "md" })
      vim.treesitter.language.register("dockerfile", { "docker" })
      vim.treesitter.language.register("json", { "jsonc" })
    end,
  },

  -- Markdown
  {
    "MeanderingProgrammer/render-markdown.nvim",
    dependencies = { "nvim-tree/nvim-web-devicons" },
    ft = { "markdown" },
    cmd = { "RenderMarkdown" },
    opts = {
      render_modes = { "n", "c", "t" },
      nested = false,
      anti_conceal = {
        enabled = true,
        ignore = {
          code_background = true,
          head_background = true,
          head_border = true,
          indent = true,
          sign = true,
          virtual_lines = true,
        },
      },
      heading = {
        sign = false,
        position = "inline",
        icons = { "󰲡 ", "󰲣 ", "󰲥 ", "󰲧 ", "󰲩 ", "󰲫 " },
        width = "full",
        left_pad = 1,
        right_pad = 1,
        border = { true, true, true, true, false, false },
        border_virtual = true,
        above = "▄",
        below = "▀",
      },
      code = {
        sign = false,
        width = "full",
        left_pad = 2,
        right_pad = 2,
        language_pad = 1,
        border = "thin",
        inline_pad = 0,
      },
      bullet = {
        icons = { "●", "○", "◆", "◇" },
        left_pad = 0,
        right_pad = 0,
      },
      checkbox = {
        enabled = true,
        right_pad = 1,
      },
      pipe_table = {
        preset = "round",
        cell = "padded",
        padding = 1,
        grid = true,
      },
      quote = {
        icon = "▎",
      },
      dash = {
        icon = "─",
        width = "full",
      },
    },
  },

  -- Keymap hints
  {
    "folke/which-key.nvim",
    event = "VeryLazy",
    opts = {
      delay = 300,
      spec = {
        { "<leader>a", group = "Agy" },
        { "<leader>f", group = "Find" },
        { "<leader>g", group = "Git" },
        { "<leader>t", group = "Tree" },
        { "<leader>w", group = "Window" },
      },
    },
  },

  -- Telescope
  {
    "nvim-telescope/telescope.nvim",
    lazy = false,
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-tree/nvim-web-devicons",
      { "nvim-telescope/telescope-fzf-native.nvim", build = "make" },
      "nvim-telescope/telescope-file-browser.nvim",
    },
    config = function()
      local telescope = require("telescope")
      telescope.setup({
        defaults = {
          vimgrep_arguments = {
            "rg",
            "--color=never",
            "--no-heading",
            "--with-filename",
            "--line-number",
            "--column",
            "--smart-case",
            "--trim",
          },
          layout_strategy = "horizontal",
          layout_config = {
            prompt_position = "top",
          },
          sorting_strategy = "ascending",
        },
        extensions = {
          fzf = {
            fuzzy = true,
            override_generic_sorter = true,
            override_file_sorter = true,
            case_mode = "smart_case",
          },
          file_browser = {
            grouped = true,
            hidden = { file_browser = true, folder_browser = true },
            hijack_netrw = false,
            respect_gitignore = false,
            select_buffer = true,
          },
        },
      })
      pcall(telescope.load_extension, "fzf")
      pcall(telescope.load_extension, "file_browser")
    end,
  },

  -- Mason
  {
    "mason-org/mason.nvim",
    opts = {},
  },

  -- Mason bridge for lspconfig
  {
    "mason-org/mason-lspconfig.nvim",
    dependencies = {
      "mason-org/mason.nvim",
      "neovim/nvim-lspconfig",
    },
    opts = {
      ensure_installed = {
        "lua_ls",
        "ts_ls",
        "html",
        "cssls",
        "jsonls",
        "phpactor",
      },
      automatic_enable = false,
    },
  },

  -- LSP + completion + snippets
  {
    "neovim/nvim-lspconfig",
    event = { "BufReadPre", "BufNewFile" },
    dependencies = {
      "hrsh7th/nvim-cmp",
      "hrsh7th/cmp-nvim-lsp",
      "hrsh7th/cmp-path",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
      "rafamadriz/friendly-snippets",
      "onsails/lspkind.nvim",
    },
    config = function()
      local capabilities = require("cmp_nvim_lsp").default_capabilities()

      vim.lsp.config("lua_ls", {
        capabilities = capabilities,
        settings = {
          Lua = {
            diagnostics = {
              globals = { "vim" },
            },
            workspace = {
              checkThirdParty = false,
            },
          },
        },
      })

      vim.lsp.config("ts_ls", {
        capabilities = capabilities,
      })

      vim.lsp.config("html", {
        capabilities = capabilities,
      })

      vim.lsp.config("cssls", {
        capabilities = capabilities,
      })

      vim.lsp.config("jsonls", {
        capabilities = capabilities,
      })

      vim.lsp.config("phpactor", {
        capabilities = capabilities,
        cmd = {
          vim.fn.exepath("php"),
          vim.fn.expand("~/.local/share/nvim/mason/packages/phpactor/phpactor.phar"),
          "language-server",
        },
      })

      vim.lsp.enable({
        "lua_ls",
        "ts_ls",
        "html",
        "cssls",
        "jsonls",
        "phpactor",
      })

      local cmp = require("cmp")
      local luasnip = require("luasnip")
      local lspkind = require("lspkind")
      local cmp_autopairs = require("nvim-autopairs.completion.cmp")

      require("luasnip.loaders.from_vscode").lazy_load()

      cmp.setup({
        snippet = {
          expand = function(args)
            luasnip.lsp_expand(args.body)
          end,
        },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then
              luasnip.expand_or_jump()
            else
              fallback()
            end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then
              cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then
              luasnip.jump(-1)
            else
              fallback()
            end
          end, { "i", "s" }),
        }),
        formatting = {
          format = lspkind.cmp_format({
            mode = "symbol_text",
            maxwidth = 50,
          }),
        },
        sources = {
          { name = "nvim_lsp" },
          { name = "luasnip" },
          { name = "path" },
        },
      })

      cmp.event:on("confirm_done", cmp_autopairs.on_confirm_done())
    end,
  },
}, {
  checker = { enabled = true, notify = false },
  change_detection = { notify = false },
})
