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

-- Комфортное чтение Markdown: перенос по словам, без colorcolumn и listchars
auc("FileType", {
  group = group,
  pattern = "markdown",
  callback = function(args)
    vim.opt_local.wrap = true
    vim.opt_local.linebreak = true
    vim.opt_local.breakindent = true
    vim.opt_local.breakindentopt = "shift:2"
    vim.opt_local.colorcolumn = ""
    vim.opt_local.list = false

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
  end,
})

-- Более тёмный фон (Catppuccin Mocha) для обычных Markdown-буферов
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
    if vim.bo[args.buf].buftype ~= "" then
      return
    end
    local win = vim.fn.bufwinid(args.buf)
    if win == -1 or not vim.api.nvim_win_is_valid(win) then
      return
    end
    if vim.bo[args.buf].filetype == "markdown" then
      vim.wo[win].winhighlight = markdown_winhl
    elseif vim.wo[win].winhighlight == markdown_winhl then
      vim.wo[win].winhighlight = ""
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
