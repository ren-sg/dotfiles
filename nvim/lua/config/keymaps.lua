-- ~/.config/nvim/lua/config/keymaps.lua

local map = vim.keymap.set
local opts = { noremap = true, silent = true }

-- -----------------------------------------------------------------------------
-- Plugins: toggles (мы убрали keys из lazy.lua, значит маппим тут)
-- -----------------------------------------------------------------------------
map("n", "<F3>", ":NvimTreeToggle<cr>", opts) -- file tree
map("n", "<F4>", ":AerialToggle<cr>", opts) -- outline
map("n", "<leader>z", ":ZenMode<cr>", { noremap = true, silent = true, desc = "Toggle Zen Mode" })
map(
  "n",
  "<leader>m",
  "<cmd>RenderMarkdown toggle<cr>",
  { noremap = true, silent = true, desc = "Toggle Markdown render" }
)
map("n", "<leader>p", function()
  require("config.markdown_preview").open_under_cursor()
end, { noremap = true, silent = true, desc = "Open Mermaid diagram or image in viewer" })

-- NvimTree root control
map("n", "<leader>tr", function()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" then
    dir = vim.fn.getcwd()
  end
  require("nvim-tree.api").tree.change_root(dir)
end, { noremap = true, silent = true, desc = "Change tree root to current file dir" })
map("n", "<leader>tf", ":NvimTreeFindFile<cr>", { noremap = true, silent = true, desc = "Find current file in tree" })

-- -----------------------------------------------------------------------------
-- Save
-- -----------------------------------------------------------------------------
-- Save (smart save: overwrite if needed)
map("i", "<C-s>", "<C-o>:write!<cr>", opts)
map("n", "<C-s>", ":write!<cr>", opts)
map("n", "<leader>s", ":write!<cr>", { noremap = true, silent = true, desc = "Save buffer" })

-- -----------------------------------------------------------------------------
-- Quit
-- -----------------------------------------------------------------------------
map("i", "<C-q>", "<esc>:q<cr>", opts)
map("n", "<C-q>", ":q<cr>", opts)
map("v", "<C-q>", "<esc>", opts)
map("n", "<leader>Q", ":qa!<cr>", { noremap = true, silent = true, desc = "Quit all without saving" })

-- map("n", "<leader>q", ":q<cr>", opts)
-- Закрывает окна diff или текущее окно
map("n", "<leader>q", function()
  if vim.wo.diff then
    local curwin = vim.api.nvim_get_current_win()

    vim.cmd("diffoff!")

    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if win ~= curwin and vim.api.nvim_win_is_valid(win) and vim.wo[win].diff then
        pcall(vim.api.nvim_win_close, win, true)
      end
    end

    return
  end

  if vim.bo.modified then
    vim.notify("Buffer has unsaved changes", vim.log.levels.WARN)
    return
  end
  vim.cmd("q")
end, { noremap = true, silent = true, desc = "Quit window or close diff" })

-- -----------------------------------------------------------------------------
-- New line below / above
-- -----------------------------------------------------------------------------
map("n", "<leader>o", "o<esc>", { noremap = true, silent = true, desc = "New line below" })
map("n", "<leader>O", "O<esc>", { noremap = true, silent = true, desc = "New line above" })

-- :only
map("n", "<leader>wo", ":only<cr>", { noremap = true, silent = true, desc = "Keep only current window" })

-- Macro replay
map("n", "Q", "@q", { noremap = true, silent = true })

-- -----------------------------------------------------------------------------
-- Quickfix/locationlist
-- -----------------------------------------------------------------------------
map("n", "]q", ":cnext<cr>zz", opts)
map("n", "[q", ":cprev<cr>zz", opts)
map("n", "]l", ":lnext<cr>zz", opts)
map("n", "[l", ":lprev<cr>zz", opts)

-- -----------------------------------------------------------------------------
-- Buffers
-- -----------------------------------------------------------------------------
map("n", "]b", ":bnext<cr>", opts)
map("n", "[b", ":bprev<cr>", opts)
map("n", "<leader>c", ":bd<cr>", { noremap = true, silent = true, desc = "Close buffer" })

-- -----------------------------------------------------------------------------
-- Window movement
-- -----------------------------------------------------------------------------
map("n", "<C-h>", "<C-w>h", opts)
map("n", "<C-j>", "<C-w>j", opts)
map("n", "<C-k>", "<C-w>k", opts)
map("n", "<C-l>", "<C-w>l", opts)

-- -----------------------------------------------------------------------------
-- Clipboard
-- -----------------------------------------------------------------------------
map("v", "<C-c>", '"+y', opts)
map("v", "<C-v>", 'c<esc>"+p', opts)
map("i", "<C-v>", "<C-r><C-o>+", opts)

-- Like vim-vinegar (устойчиво, без <C-R>=...)
map("n", "-", function()
  local dir = (vim.fn.empty(vim.fn.expand("%")) == 1) and "." or vim.fn.expand("%:p:h")
  vim.cmd.edit(dir)
end, opts)

-- Store big j/k jumps in jumplist
map("n", "k", function()
  if vim.v.count > 5 then
    return "m'" .. vim.v.count .. "k"
  end
  return "k"
end, { expr = true, noremap = true, silent = true })

map("n", "j", function()
  if vim.v.count > 5 then
    return "m'" .. vim.v.count .. "j"
  end
  return "j"
end, { expr = true, noremap = true, silent = true })

-- -----------------------------------------------------------------------------
-- Config edit/reload
-- -----------------------------------------------------------------------------
map("n", "<leader>i", ":e $MYVIMRC<cr>", { noremap = true, silent = true, desc = "Edit init.lua" })
map("n", "<leader>ic", ":source $MYVIMRC<cr>", { noremap = true, silent = true, desc = "Reload init.lua" })

-- Last buffer
map("n", "<leader><leader>", "<C-^>", { noremap = true, silent = true, desc = "Switch to last buffer" })

-- Folding
map("n", "<Tab>", "za", { noremap = true, silent = true })

-- -----------------------------------------------------------------------------
-- Commentary (<Plug> mapping needs remap=true)
-- -----------------------------------------------------------------------------
map("n", "gc", "<Plug>Commentary", { remap = true })
map("n", "gcc", "<Plug>CommentaryLine", { remap = true })

-- -----------------------------------------------------------------------------
-- Tmux navigator
-- -----------------------------------------------------------------------------
map("n", "<M-h>", ":TmuxNavigateLeft<cr>", opts)
map("n", "<M-j>", ":TmuxNavigateDown<cr>", opts)
map("n", "<M-k>", ":TmuxNavigateUp<cr>", opts)
map("n", "<M-l>", ":TmuxNavigateRight<cr>", opts)
map("n", "<M-\\>", ":TmuxNavigatePrevious<cr>", opts)

-- -----------------------------------------------------------------------------
-- Git (LazyGit + Diffview + Gitsigns)
-- -----------------------------------------------------------------------------
map("n", "<leader>gg", "<cmd>LazyGit<cr>", { silent = true, desc = "Git: LazyGit" })

map("n", "<leader>gd", "<cmd>DiffviewOpen<cr>", { silent = true, desc = "Git: Diff working tree" })
map("n", "<leader>gD", function()
  local current_file = vim.fn.expand("%:p")
  local current_dir = vim.fn.expand("%:p:h")

  local raw_branches = vim.fn.systemlist({ "git", "branch", "--all", "--format=%(refname:short)" })
  if vim.v.shell_error ~= 0 then
    vim.notify("Not a git repository", vim.log.levels.WARN)
    return
  end

  local seen = {}
  local branches = {}
  for _, b in ipairs(raw_branches) do
    local name = vim.trim(b)
    if name ~= "" and name ~= "HEAD" and not name:match("/HEAD$") and not seen[name] then
      seen[name] = true
      table.insert(branches, name)
    end
  end

  if #branches == 0 then
    vim.notify("No git branches found", vim.log.levels.WARN)
    return
  end

  local pickers = require("telescope.pickers")
  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")

  pickers
    .new({}, {
      prompt_title = "Diff vs Branch (<CR>: repo, <C-f>: file, <C-d>: dir)",
      finder = finders.new_table({ results = branches }),
      sorter = conf.generic_sorter({}),
      attach_mappings = function(prompt_bufnr, map_local)
        local function selected_branch()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          return entry and entry[1] or nil
        end

        actions.select_default:replace(function()
          local branch = selected_branch()
          if not branch then
            return
          end
          vim.cmd("DiffviewOpen " .. branch .. "...HEAD")
        end)

        map_local({ "i", "n" }, "<C-f>", function()
          local branch = selected_branch()
          if not branch then
            return
          end
          if current_file ~= "" and vim.fn.filereadable(current_file) == 1 then
            vim.cmd("DiffviewOpen " .. branch .. "...HEAD -- " .. vim.fn.fnameescape(current_file))
          else
            vim.notify("No current file to diff", vim.log.levels.WARN)
          end
        end)

        map_local({ "i", "n" }, "<C-d>", function()
          local branch = selected_branch()
          if not branch then
            return
          end
          if current_dir ~= "" and vim.fn.isdirectory(current_dir) == 1 then
            vim.cmd("DiffviewOpen " .. branch .. "...HEAD -- " .. vim.fn.fnameescape(current_dir))
          else
            vim.notify("No current directory to diff", vim.log.levels.WARN)
          end
        end)

        return true
      end,
    })
    :find()
end, { silent = true, desc = "Git: Diff against branch" })
map("n", "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", { silent = true, desc = "Git: File history" })
map("n", "<leader>gH", "<cmd>DiffviewFileHistory<cr>", { silent = true, desc = "Git: Repo history" })
map("n", "<leader>gq", "<cmd>DiffviewClose<cr>", { silent = true, desc = "Git: Close Diffview" })

map("n", "]h", function()
  if vim.wo.diff then
    vim.cmd.normal({ "]c", bang = true })
  else
    require("gitsigns").nav_hunk("next")
  end
end, { silent = true, desc = "Next git hunk" })
map("n", "[h", function()
  if vim.wo.diff then
    vim.cmd.normal({ "[c", bang = true })
  else
    require("gitsigns").nav_hunk("prev")
  end
end, { silent = true, desc = "Previous git hunk" })
map("n", "<leader>gp", function()
  require("gitsigns").preview_hunk()
end, { silent = true, desc = "Git: Preview hunk" })
map("n", "<leader>gS", function()
  require("gitsigns").stage_hunk()
end, { silent = true, desc = "Git: Stage hunk" })
map("x", "<leader>gS", function()
  require("gitsigns").stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
end, { silent = true, desc = "Git: Stage selection" })
map("n", "<leader>gr", function()
  require("gitsigns").reset_hunk()
end, { silent = true, desc = "Git: Reset hunk" })
map("x", "<leader>gr", function()
  require("gitsigns").reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
end, { silent = true, desc = "Git: Reset selection" })
map("n", "<leader>gB", function()
  require("gitsigns").toggle_current_line_blame()
end, { silent = true, desc = "Git: Toggle line blame" })

-- -----------------------------------------------------------------------------
-- Formatter
-- -----------------------------------------------------------------------------
map("n", "<leader>F", function()
  require("conform").format({
    lsp_format = "fallback",
    async = false,
    timeout_ms = 1000,
  })
end, { silent = true, desc = "Format buffer" })

-- -----------------------------------------------------------------------------
-- EasyMotion (limit modes explicitly; remap for <Plug>)
-- -----------------------------------------------------------------------------
map("n", "s", "<Plug>(easymotion-overwin-f2)", { remap = true })
map({ "n", "x", "o" }, "<leader>l", "<Plug>(easymotion-lineforward)", { remap = true })
map({ "n", "x", "o" }, "<leader>j", "<Plug>(easymotion-j)", { remap = true })
map({ "n", "x", "o" }, "<leader>k", "<Plug>(easymotion-k)", { remap = true })
map({ "n", "x", "o" }, "<leader>h", "<Plug>(easymotion-linebackward)", { remap = true })

-- -----------------------------------------------------------------------------
-- Telescope (respects project .ignore via rg --no-ignore-vcs when present)
-- -----------------------------------------------------------------------------
local builtin = require("telescope.builtin")

local function has_project_ignore()
  return vim.fn.filereadable(vim.fn.getcwd() .. "/.ignore") == 1
end

local function rg_common_args()
  if has_project_ignore() then
    return { "--hidden", "--no-ignore-vcs", "--glob", "!.git/*" }
  end
  return { "--hidden", "--glob", "!.git/*" }
end

local function rg_find_command()
  local cmd = { "rg", "--files" }
  vim.list_extend(cmd, rg_common_args())
  return cmd
end

local function fd_dir_command()
  local cmd = { "fd", "--type", "d", "--hidden", "--exclude", ".git" }
  if has_project_ignore() then
    table.insert(cmd, "--no-ignore-vcs")
  end
  return cmd
end

map("n", "<leader>ff", function()
  builtin.find_files({ find_command = rg_find_command() })
end, { silent = true, desc = "Find files" })
map("n", "<leader>fd", function()
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local root = vim.fn.getcwd()

  local function selected_dir(prompt_bufnr)
    local entry = action_state.get_selected_entry()
    if not entry then
      return nil
    end
    local path = entry.path or entry[1]
    if not path or path == "" then
      return nil
    end
    if vim.fn.isabsolutepath(path) == 0 then
      path = root .. "/" .. path
    end
    actions.close(prompt_bufnr)
    return vim.fs.normalize(path)
  end

  builtin.find_files({
    prompt_title = "Find Directory (<CR>: browse, <C-f>: files, <C-g>: grep, <C-o>: tree)",
    find_command = fd_dir_command(),
    attach_mappings = function(prompt_bufnr, map_local)
      actions.select_default:replace(function()
        local dir = selected_dir(prompt_bufnr)
        if not dir then
          return
        end
        require("telescope").extensions.file_browser.file_browser({
          path = dir,
          cwd = dir,
          prompt_title = "Browse " .. vim.fn.fnamemodify(dir, ":."),
        })
      end)

      map_local({ "i", "n" }, "<C-f>", function()
        local dir = selected_dir(prompt_bufnr)
        if not dir then
          return
        end
        builtin.find_files({
          prompt_title = "Files in " .. vim.fn.fnamemodify(dir, ":."),
          cwd = dir,
          find_command = rg_find_command(),
        })
      end)

      map_local({ "i", "n" }, "<C-g>", function()
        local dir = selected_dir(prompt_bufnr)
        if not dir then
          return
        end
        builtin.live_grep({
          prompt_title = "Grep in " .. vim.fn.fnamemodify(dir, ":."),
          cwd = dir,
          additional_args = rg_common_args,
        })
      end)

      map_local({ "i", "n" }, "<C-o>", function()
        local dir = selected_dir(prompt_bufnr)
        if not dir then
          return
        end
        require("nvim-tree.api").tree.find_file({ buf = dir, open = true, focus = true })
      end)

      return true
    end,
  })
end, { silent = true, desc = "Find directory" })
map("n", "<leader>fe", function()
  local dir = vim.fn.expand("%:p:h")
  if dir == "" or vim.fn.isdirectory(dir) == 0 then
    dir = vim.fn.getcwd()
  end
  require("telescope").extensions.file_browser.file_browser({
    path = dir,
    cwd = dir,
    select_buffer = true,
  })
end, { silent = true, desc = "File browser (current dir)" })
map("n", "<leader>fg", function()
  builtin.live_grep({ additional_args = rg_common_args })
end, { silent = true, desc = "Find text (live grep)" })
map("n", "<leader>fw", function()
  builtin.grep_string({ additional_args = rg_common_args })
end, { silent = true, desc = "Find word under cursor" })
map("x", "<leader>fw", function()
  local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() })
  local text = vim.trim(table.concat(lines, " "))
  local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
  vim.api.nvim_feedkeys(esc, "x", false)
  if text == "" then
    return
  end
  builtin.grep_string({ search = text, additional_args = rg_common_args })
end, { silent = true, desc = "Find selection" })
map("n", "<leader>fr", builtin.oldfiles, { silent = true, desc = "Recent files" })
map("n", "<leader>fb", builtin.buffers, { silent = true, desc = "Buffers" })
map("n", "<leader><CR>", builtin.buffers, { silent = true, desc = "Buffers" })
map("n", "<leader>y", builtin.current_buffer_fuzzy_find, { silent = true, desc = "Search in current buffer" })
map("n", "<leader>`", builtin.marks, { silent = true, desc = "Marks" })
map("n", "<leader>fc", builtin.colorscheme, { silent = true, desc = "Colorschemes" })
map("n", "<leader>fh", builtin.help_tags, { silent = true, desc = "Help tags" })

map("n", "<leader>gs", builtin.git_status, { silent = true, desc = "Git status" })
map("n", "<leader>gc", builtin.git_commits, { silent = true, desc = "Git commits" })
map("n", "<leader>gb", builtin.git_branches, { silent = true, desc = "Git branches" })

map("n", "K", vim.lsp.buf.hover, opts)

-- LSP navigation/actions
map("n", "gd", vim.lsp.buf.definition, opts)
map("n", "gD", vim.lsp.buf.declaration, opts)
map("n", "gi", vim.lsp.buf.implementation, opts)
map("n", "gr", vim.lsp.buf.references, opts)
map("n", "<leader>rn", vim.lsp.buf.rename, opts)
map("n", "<leader>ca", vim.lsp.buf.code_action, opts)
map("n", "<leader>e", vim.diagnostic.open_float, opts)
map("n", "[d", function()
  vim.diagnostic.jump({ count = -1, float = true })
end, { noremap = true, silent = true, desc = "Previous diagnostic" })
map("n", "]d", function()
  vim.diagnostic.jump({ count = 1, float = true })
end, { noremap = true, silent = true, desc = "Next diagnostic" })

-- -----------------------------------------------------------------------------
-- Antigravity CLI (agy) tmux integration
-- -----------------------------------------------------------------------------
local agy = require("config.agy")
agy.setup()

map("n", "<leader>at", agy.toggle, { silent = true, desc = "Agy: toggle integration" })
map("n", "<leader>af", function()
  agy.send_file({ focus = false })
end, { silent = true, desc = "Agy: send current file" })
map("n", "<leader>aF", function()
  agy.send_file({ focus = true })
end, { silent = true, desc = "Agy: send current file & focus" })
map({ "n", "x" }, "<leader>as", function()
  agy.send_selection({ focus = false })
end, { silent = true, desc = "Agy: send line/selection" })
map({ "n", "x" }, "<leader>aS", function()
  agy.send_selection({ focus = true })
end, { silent = true, desc = "Agy: send line/selection & focus" })
map("n", "<leader>ab", function()
  agy.send_buffers({ focus = false })
end, { silent = true, desc = "Agy: send all open buffers" })
map("n", "<leader>ad", function()
  agy.send_diagnostics({ focus = false })
end, { silent = true, desc = "Agy: send buffer LSP diagnostics" })
map({ "n", "x" }, "<leader>ay", agy.yank_ref, { silent = true, desc = "Agy: copy @path[:lines] to clipboard" })
map("n", "<leader>ao", agy.open_or_focus, { silent = true, desc = "Agy: focus or open tmux pane" })
map("n", "<leader>an", agy.open_last_response, { silent = true, desc = "Agy: open last response" })
map("n", "<leader>aN", agy.pick_response, { silent = true, desc = "Agy: pick response from history" })
