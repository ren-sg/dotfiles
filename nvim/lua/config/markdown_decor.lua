-- ~/.config/nvim/lua/config/markdown_decor.lua
-- Дополнительный отступ после заголовков, между пунктами списков и цветовые бейджи статусов

local M = {}

local ns = vim.api.nvim_create_namespace("markdown_decor")
M.ns = ns

local badge_hl = {
  NEW = "MarkdownBadgeNew",
  ADD = "MarkdownBadgeNew",
  ADDED = "MarkdownBadgeNew",
  CREATE = "MarkdownBadgeNew",
  CREATED = "MarkdownBadgeNew",

  MODIFY = "MarkdownBadgeModify",
  MODIFIED = "MarkdownBadgeModify",
  UPDATE = "MarkdownBadgeModify",
  UPDATED = "MarkdownBadgeModify",
  EDIT = "MarkdownBadgeModify",
  EDITED = "MarkdownBadgeModify",
  CHANGE = "MarkdownBadgeModify",
  CHANGED = "MarkdownBadgeModify",
  REFACTOR = "MarkdownBadgeModify",

  DELETE = "MarkdownBadgeDelete",
  DELETED = "MarkdownBadgeDelete",
  REMOVE = "MarkdownBadgeDelete",
  REMOVED = "MarkdownBadgeDelete",

  MOVE = "MarkdownBadgeMove",
  MOVED = "MarkdownBadgeMove",
  RENAME = "MarkdownBadgeMove",
  RENAMED = "MarkdownBadgeMove",
}

local function ensure_fallback_highlights()
  vim.api.nvim_set_hl(0, "MarkdownBadgeNew", { fg = "#a6e3a1", bg = "#24342d", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MarkdownBadgeModify", { fg = "#f9e2af", bg = "#353028", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MarkdownBadgeDelete", { fg = "#f38ba8", bg = "#3a252e", bold = true, default = true })
  vim.api.nvim_set_hl(0, "MarkdownBadgeMove", { fg = "#89dceb", bg = "#22333b", bold = true, default = true })
end

local function match_fence_open(line)
  local bt_marker = line:match("^%s*(`+)")
  if bt_marker and #bt_marker >= 3 then
    return { char = "`", len = #bt_marker }
  end
  local tilde_marker = line:match("^%s*(~+)")
  if tilde_marker and #tilde_marker >= 3 then
    return { char = "~", len = #tilde_marker }
  end
  return nil
end

local function is_fence_close(line, open_fence)
  local pat = open_fence.char == "`" and "^%s*(`+)%s*$" or "^%s*(~+)%s*$"
  local close_marker = line:match(pat)
  return close_marker ~= nil and #close_marker >= open_fence.len
end

local function list_item_indent(line)
  local indent = line:match("^(%s*)[-*+]%s+")
  if indent then
    return #indent
  end
  indent = line:match("^(%s*)%d+[.)]%s+")
  if indent then
    return #indent
  end
  return nil
end

local function window_text_width(buf)
  local win = vim.fn.bufwinid(buf)
  if win ~= -1 and vim.api.nvim_win_is_valid(win) then
    local info = vim.fn.getwininfo(win)[1]
    if info and info.width and info.textoff then
      return math.max(1, info.width - info.textoff)
    end
    return math.max(1, vim.api.nvim_win_get_width(win))
  end
  return 80
end

local function visible_line_width(line)
  local visible = line:gsub("%[([^%]]+)%]%([^%)]+%)", "  %1")
  visible = visible:gsub("`", "")
  visible = visible:gsub("%*%*", "")
  visible = visible:gsub("__", "")
  return vim.fn.strdisplaywidth(visible)
end

--- Применяет extmark-оформление к Markdown-буферу
---@param buf integer
---@param opts? { text_width?: integer }
function M.apply(buf, opts)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end

  ensure_fallback_highlights()
  vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)

  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local text_width = (opts and opts.text_width) or window_text_width(buf)
  local open_fence = nil
  local prev_list_indent = nil
  local prev_list_multiline = false

  for i, line in ipairs(lines) do
    if open_fence then
      if is_fence_close(line, open_fence) then
        open_fence = nil
      end
    else
      local fence = match_fence_open(line)
      if fence then
        open_fence = fence
        prev_list_indent = nil
        prev_list_multiline = false
      else
        local lnum = i - 1
        local hashes = line:match("^%s*(#+)%s+")
        local is_heading = hashes ~= nil and #hashes <= 6

        -- Виртуальная пустая строка ПЕРЕД следующей строкой (чтобы нижняя граница заголовка
        -- render-markdown.nvim оставалась приклеена к самому заголовку)
        if is_heading then
          prev_list_indent = nil
          prev_list_multiline = false
          local next_line = lines[i + 1]
          if next_line and vim.trim(next_line) ~= "" then
            vim.api.nvim_buf_set_extmark(buf, ns, lnum + 1, 0, {
              virt_lines = { { { "", "MarkdownNormal" } } },
              virt_lines_above = true,
              priority = 100,
            })
          end
        else
          local cur_indent = list_item_indent(line)
          if cur_indent ~= nil then
            if prev_list_indent ~= nil and cur_indent <= prev_list_indent and prev_list_multiline then
              vim.api.nvim_buf_set_extmark(buf, ns, lnum, 0, {
                virt_lines = { { { "", "MarkdownNormal" } } },
                virt_lines_above = true,
                priority = 100,
              })
            end
            prev_list_indent = cur_indent
            prev_list_multiline = visible_line_width(line) > text_width
          elseif vim.trim(line) == "" or not line:match("^%s+") then
            prev_list_indent = nil
            prev_list_multiline = false
          elseif prev_list_indent ~= nil then
            prev_list_multiline = true
          end
        end

        -- Подсветка бейджей [NEW], [MODIFY]/[MODIFIED], [DELETE], [MOVE]/[RENAME]
        local pos = 1
        while true do
          local s, e, tag = line:find("%[(%u+)%]", pos)
          if not s then
            break
          end
          if line:sub(e + 1, e + 1) ~= "(" then
            local hl = badge_hl[tag]
            if hl then
              vim.api.nvim_buf_set_extmark(buf, ns, lnum, s - 1, {
                end_row = lnum,
                end_col = e,
                hl_group = hl,
                priority = 500,
              })
            end
          end
          pos = e + 1
        end
      end
    end
  end
end

--- Подключает автообновление декораций для Markdown-буфера
---@param buf integer
function M.attach(buf)
  if not buf or not vim.api.nvim_buf_is_valid(buf) then
    return
  end
  if vim.b[buf].markdown_decor_attached then
    M.apply(buf)
    return
  end
  vim.b[buf].markdown_decor_attached = true

  local group = vim.api.nvim_create_augroup("markdown_decor_" .. tostring(buf), { clear = true })
  vim.api.nvim_create_autocmd({ "BufWinEnter", "TextChanged", "TextChangedI" }, {
    group = group,
    buffer = buf,
    callback = function(args)
      M.apply(args.buf)
    end,
  })
  vim.api.nvim_create_autocmd("WinResized", {
    group = group,
    callback = function()
      if vim.api.nvim_buf_is_valid(buf) and vim.fn.bufwinid(buf) ~= -1 then
        M.apply(buf)
      end
    end,
  })

  M.apply(buf)
end

return M
