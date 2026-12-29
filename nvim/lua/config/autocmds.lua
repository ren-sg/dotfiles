local aug = vim.api.nvim_create_augroup
local auc = vim.api.nvim_create_autocmd
local group = aug("my_autocmds", { clear = true })

auc("FileType", {
  group = group,
  pattern = "html",
  callback = function()
    vim.opt_local.omnifunc = "htmlcomplete#CompleteTags"
    vim.opt_local.cindent = false
  end,
})

auc("FileType", {
  group = group,
  pattern = "xml",
  callback = function()
    vim.opt_local.omnifunc = "xmlcomplete#CompleteTags"
    vim.opt_local.cindent = false
  end,
})

-- Автоперезагрузка буферов при изменениях на диске (например, правках от agy)
auc({ "FocusGained", "BufEnter", "CursorHold", "CursorHoldI" }, {
  group = group,
  callback = function()
    if vim.fn.mode() ~= "c" and vim.bo.buftype == "" then
      vim.cmd("checktime")
    end
  end,
})

-- Комфортное чтение Markdown: навигация по визуальным строкам, ссылки и паттерн списков
auc("FileType", {
  group = group,
  pattern = "markdown",
  callback = function(args)
    vim.bo[args.buf].formatlistpat = "^\\s*\\(\\d\\+[\\]:.)}\\t ]\\|[-*+]\\)\\s\\+"

    vim.keymap.set("n", "j", function()
      if vim.v.count > 5 then
        return "m'" .. vim.v.count .. "j"
      end
      return vim.v.count == 0 and "gj" or "j"
    end, { buffer = args.buf, expr = true, noremap = true, silent = true })

    vim.keymap.set("n", "k", function()
      if vim.v.count > 5 then
        return "m'" .. vim.v.count .. "k"
      end
      return vim.v.count == 0 and "gk" or "k"
    end, { buffer = args.buf, expr = true, noremap = true, silent = true })

    vim.keymap.set("n", "gx", function()
      require("config.markdown_preview").open_link_under_cursor()
    end, { buffer = args.buf, noremap = true, silent = true, desc = "Open Markdown link under cursor" })

    vim.keymap.set(
      "n",
      "<C-LeftMouse>",
      "<LeftMouse><cmd>lua require('config.markdown_preview').open_link_under_cursor()<cr>",
      { buffer = args.buf, noremap = true, silent = true, desc = "Open Markdown link under mouse" }
    )

    require("config.markdown_decor").attach(args.buf)
  end,
})

-- Более тёмный фон (Catppuccin Mocha) и оконные опции переноса для Markdown-буферов
local markdown_winhl = table.concat({
  "Normal:MarkdownNormal",
  "NormalNC:MarkdownNormal",
  "SignColumn:MarkdownNormal",
  "FoldColumn:MarkdownNormal",
  "EndOfBuffer:MarkdownEndOfBuffer",
  "CursorLine:MarkdownCursorLine",
}, ",")

auc({ "BufWinEnter", "FileType" }, {
  group = group,
  callback = function(args)
    if vim.bo[args.buf].buftype ~= "" and not vim.b[args.buf].agy_response then
      return
    end
    local win = vim.api.nvim_get_current_win()
    if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= args.buf then
      win = vim.fn.bufwinid(args.buf)
    end
    if win == -1 or not vim.api.nvim_win_is_valid(win) then
      return
    end
    if vim.bo[args.buf].filetype == "markdown" then
      vim.wo[win].winhighlight = markdown_winhl
      vim.wo[win].wrap = true
      vim.wo[win].linebreak = true
      vim.wo[win].breakindent = true
      vim.wo[win].breakindentopt = "list:-1"
      vim.wo[win].colorcolumn = ""
      vim.wo[win].list = false
    elseif vim.wo[win].winhighlight == markdown_winhl then
      vim.wo[win].winhighlight = ""
      vim.wo[win].wrap = vim.go.wrap
      vim.wo[win].linebreak = vim.go.linebreak
      vim.wo[win].breakindent = vim.go.breakindent
      vim.wo[win].breakindentopt = vim.go.breakindentopt
      vim.wo[win].colorcolumn = vim.go.colorcolumn
      vim.wo[win].list = vim.go.list
    end
  end,
})

-- Отключать нумерацию строк в служебных панелях (lazygit выставляет filetype после WinEnter)
auc("FileType", {
  group = group,
  pattern = { "lazygit", "DiffviewFiles", "DiffviewFileHistory" },
  callback = function()
    vim.opt_local.number = false
    vim.opt_local.relativenumber = false
  end,
})
