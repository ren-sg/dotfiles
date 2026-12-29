-- ~/.config/nvim/lua/config/agy_response.lua
-- Просмотр ответов Antigravity CLI (agy) в текущем окне Neovim

local M = {}

local state = {
  buf = nil,
  prev_buf_by_win = {},
  conv_id = nil,
  transcript_path = nil,
  responses = {},
  index = 0,
}

local function notify(msg, level)
  vim.notify("[agy] " .. msg, level or vim.log.levels.INFO)
end

local function default_brain_dir()
  local home = vim.env.HOME or vim.fn.expand("~")
  return home .. "/.gemini/antigravity-cli/brain"
end

local function get_utc_offset()
  local now = os.time()
  local utc_t = os.date("!*t", now)
  utc_t.isdst = false
  return os.difftime(now, os.time(utc_t))
end

local function format_local_time(iso_str, fmt)
  if type(iso_str) ~= "string" or iso_str == "" then
    return ""
  end
  local y, mo, d, h, mi, s = iso_str:match("^(%d%d%d%d)%-(%d%d)%-(%d%d)T(%d%d):(%d%d):(%d%d)")
  if not y then
    return iso_str
  end
  local ok, ts = pcall(os.time, {
    year = tonumber(y),
    month = tonumber(mo),
    day = tonumber(d),
    hour = tonumber(h),
    min = tonumber(mi),
    sec = tonumber(s),
  })
  if not ok or not ts then
    return iso_str
  end
  local local_ts = ts + get_utc_offset()
  return os.date(fmt or "%H:%M:%S", local_ts)
end

local function truncate_utf8(str, max_chars)
  if not str or str == "" then
    return ""
  end
  if vim.fn.strchars(str) <= max_chars then
    return str
  end
  return vim.fn.strcharpart(str, 0, max_chars - 1) .. "…"
end

local function first_nonempty_line(text)
  if type(text) ~= "string" then
    return ""
  end
  for line in text:gmatch("[^\r\n]+") do
    local trimmed = vim.trim(line)
    if trimmed ~= "" then
      return trimmed
    end
  end
  return ""
end

local function extract_prompt_text(content)
  if type(content) ~= "string" then
    return ""
  end
  local inner = content:match("<USER_REQUEST>%s*(.-)%s*</USER_REQUEST>") or content
  return vim.trim(inner:gsub("%s+", " "))
end

local function copy_to_clipboard(text)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
end

--- Возвращает список найденных transcript*.jsonl, отсортированных по mtime (свежие сверху)
---@param brain_dir? string
---@return table[]
function M.list_transcripts(brain_dir)
  local dir = brain_dir or default_brain_dir()
  local handle = vim.uv.fs_scandir(dir)
  if not handle then
    return {}
  end

  local results = {}
  while true do
    local name, entry_type = vim.uv.fs_scandir_next(handle)
    if not name then
      break
    end
    if entry_type == "directory" or entry_type == "link" or entry_type == nil then
      local base = dir .. "/" .. name .. "/.system_generated/logs"
      local candidates = {
        base .. "/transcript_full.jsonl",
        base .. "/transcript.jsonl",
      }
      for _, path in ipairs(candidates) do
        local stat = vim.uv.fs_stat(path)
        if stat and stat.type == "file" and (stat.size or 0) > 0 then
          table.insert(results, {
            conv_id = name,
            path = path,
            mtime_sec = (stat.mtime and stat.mtime.sec) or 0,
            mtime_nsec = (stat.mtime and stat.mtime.nsec) or 0,
            size = stat.size or 0,
          })
          break
        end
      end
    end
  end

  table.sort(results, function(a, b)
    if a.mtime_sec ~= b.mtime_sec then
      return a.mtime_sec > b.mtime_sec
    end
    return a.mtime_nsec > b.mtime_nsec
  end)

  return results
end

--- Парсит transcript JSONL, извлекая ответы модели и предшествующий USER_INPUT
---@param path string
---@param conv_id? string
---@return table[]
function M.parse_transcript(path, conv_id)
  if not path or path == "" then
    return {}
  end
  local f = io.open(path, "r")
  if not f then
    return {}
  end

  local responses = {}
  local last_prompt = ""

  for line in f:lines() do
    if line:find('"USER_INPUT"', 1, true) or line:find('RESPONSE"', 1, true) then
      local ok, obj = pcall(vim.json.decode, line)
      if ok and type(obj) == "table" then
        if obj.type == "USER_INPUT" and type(obj.content) == "string" then
          last_prompt = extract_prompt_text(obj.content)
        elseif
          obj.source == "MODEL"
          and type(obj.type) == "string"
          and obj.type:match("RESPONSE$") ~= nil
          and type(obj.content) == "string"
          and vim.trim(obj.content) ~= ""
        then
          table.insert(responses, {
            step_index = obj.step_index or 0,
            created_at = obj.created_at or "",
            model = obj.model or "",
            content = obj.content,
            prompt = last_prompt,
            conv_id = conv_id or "",
            transcript_path = path,
            index_in_conv = 0,
            total_in_conv = 0,
          })
        end
      end
    end
  end

  f:close()

  local total = #responses
  for i, resp in ipairs(responses) do
    resp.index_in_conv = i
    resp.total_in_conv = total
  end

  return responses
end

--- Находит все fenced-блоки кода (``` и ~~~ с учётом длины забора)
---@param lines string[]
---@return table[]
function M.extract_code_blocks(lines)
  local blocks = {}
  local open_fence = nil

  for i, line in ipairs(lines) do
    if not open_fence then
      local bt_marker, bt_info = line:match("^%s*(`+)(.*)$")
      local tilde_marker, tilde_info = line:match("^%s*(~+)(.*)$")
      local marker, info
      if bt_marker and #bt_marker >= 3 then
        marker, info = bt_marker, bt_info
      elseif tilde_marker and #tilde_marker >= 3 then
        marker, info = tilde_marker, tilde_info
      end
      if marker then
        open_fence = {
          char = marker:sub(1, 1),
          len = #marker,
          start_fence = i,
          lang = vim.trim(info or ""),
        }
      end
    else
      local pat = open_fence.char == "`" and "^%s*(`+)%s*$" or "^%s*(~+)%s*$"
      local close_marker = line:match(pat)
      if close_marker and #close_marker >= open_fence.len then
        table.insert(blocks, {
          start_fence = open_fence.start_fence,
          end_fence = i,
          content_start = open_fence.start_fence + 1,
          content_end = i - 1,
          lang = open_fence.lang,
        })
        open_fence = nil
      end
    end
  end

  if open_fence then
    table.insert(blocks, {
      start_fence = open_fence.start_fence,
      end_fence = #lines,
      content_start = open_fence.start_fence + 1,
      content_end = #lines,
      lang = open_fence.lang,
    })
  end

  return blocks
end

--- Копирует блок кода под курсором (или единственный блок в ответе) с сохранением отступов
---@param buf? integer
---@return boolean
function M.yank_code_block(buf)
  local target_buf = buf or vim.api.nvim_get_current_buf()
  local lines = vim.api.nvim_buf_get_lines(target_buf, 0, -1, false)
  local blocks = M.extract_code_blocks(lines)

  if #blocks == 0 then
    notify("В ответе нет блоков кода", vim.log.levels.WARN)
    return false
  end

  local cur_line = vim.api.nvim_win_get_cursor(0)[1]
  local chosen = nil
  local sole = false

  for _, block in ipairs(blocks) do
    if cur_line >= block.start_fence and cur_line <= block.end_fence then
      chosen = block
      break
    end
  end

  if not chosen then
    if #blocks == 1 then
      chosen = blocks[1]
      sole = true
    else
      notify(
        string.format("Курсор не внутри блока кода (блоков в ответе: %d)", #blocks),
        vim.log.levels.WARN
      )
      return false
    end
  end

  local code_lines = {}
  for i = chosen.content_start, chosen.content_end do
    table.insert(code_lines, lines[i])
  end

  copy_to_clipboard(table.concat(code_lines, "\n"))

  local lang_part = chosen.lang ~= "" and (" (" .. chosen.lang .. ")") or ""
  local prefix = sole and "Скопирован единственный блок кода"
    or "Скопирован блок кода"
  notify(string.format("%s%s: %d стр.", prefix, lang_part, #code_lines))
  return true
end

local function ensure_buffer()
  if state.buf and vim.api.nvim_buf_is_valid(state.buf) then
    return state.buf
  end

  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].buftype = "nofile"
  vim.bo[buf].bufhidden = "hide"
  vim.bo[buf].buflisted = false
  vim.bo[buf].swapfile = false
  vim.bo[buf].modifiable = false
  -- Выставляем флаг ДО filetype и показа в окне, чтобы autocmds.lua применил MarkdownNormal
  vim.b[buf].agy_response = true
  pcall(vim.api.nvim_buf_set_name, buf, "agy://response")
  vim.bo[buf].filetype = "markdown"

  local map_opts = { buffer = buf, noremap = true, silent = true }
  vim.keymap.set("n", "q", function()
    M.close_viewer()
  end, vim.tbl_extend("force", map_opts, { desc = "Agy response: close viewer" }))
  vim.keymap.set("n", "r", function()
    M.refresh()
  end, vim.tbl_extend("force", map_opts, { desc = "Agy response: refresh latest" }))
  vim.keymap.set("n", "[r", function()
    M.prev_response()
  end, vim.tbl_extend("force", map_opts, { desc = "Agy response: previous response" }))
  vim.keymap.set("n", "]r", function()
    M.next_response()
  end, vim.tbl_extend("force", map_opts, { desc = "Agy response: next response" }))
  vim.keymap.set("n", "yc", function()
    M.yank_code_block(buf)
  end, vim.tbl_extend("force", map_opts, { desc = "Agy response: yank code block" }))

  state.buf = buf
  return buf
end

local function open_in_window(buf)
  local agy = require("config.agy")
  local target_win = agy.find_code_window()
  if target_win then
    vim.api.nvim_set_current_win(target_win)
  else
    vim.cmd("vsplit")
  end

  local win = vim.api.nvim_get_current_win()
  local cur_buf = vim.api.nvim_win_get_buf(win)
  if cur_buf ~= buf and vim.api.nvim_buf_is_valid(cur_buf) then
    state.prev_buf_by_win[win] = cur_buf
  end

  vim.api.nvim_win_set_buf(win, buf)
  return win
end

local function render_current(win)
  local resp = state.responses[state.index]
  if not resp then
    return false
  end

  local buf = ensure_buffer()
  local normalized = (resp.content or ""):gsub("\r\n", "\n")
  local lines = vim.split(normalized, "\n", { plain = true })

  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.bo[buf].modified = false
  if not vim.treesitter.highlighter.active[buf] then
    pcall(vim.treesitter.start, buf, "markdown")
  end
  pcall(require("config.markdown_decor").apply, buf)

  if win and vim.api.nvim_win_is_valid(win) then
    pcall(vim.api.nvim_win_set_cursor, win, { 1, 0 })
  end

  local time_str = format_local_time(resp.created_at, "%H:%M:%S")
  local time_part = time_str ~= "" and (" (" .. time_str .. ")") or ""
  notify(
    string.format(
      "Ответ %d/%d%s · [r/]r: история · r: обновить · yc: блок кода · q: назад",
      state.index,
      #state.responses,
      time_part
    )
  )
  return true
end

--- Закрывает буфер просмотра ответа, возвращая предыдущий буфер в текущем окне
function M.close_viewer()
  local win = vim.api.nvim_get_current_win()
  local prev = state.prev_buf_by_win[win]
  state.prev_buf_by_win[win] = nil

  if prev and vim.api.nvim_buf_is_valid(prev) and prev ~= state.buf then
    vim.api.nvim_win_set_buf(win, prev)
    return
  end

  local alt = vim.fn.bufnr("#")
  if alt > 0 and vim.api.nvim_buf_is_valid(alt) and alt ~= state.buf then
    vim.api.nvim_win_set_buf(win, alt)
    return
  end

  if #vim.api.nvim_tabpage_list_wins(0) > 1 then
    vim.api.nvim_win_close(win, false)
    return
  end

  vim.cmd("enew")
end

--- Открывает конкретный ответ в текущем окне кода
---@param conv_id string
---@param transcript_path string
---@param responses table[]
---@param index integer
---@return boolean
function M.open_response(conv_id, transcript_path, responses, index)
  if not responses or #responses == 0 then
    notify("Нет ответов для отображения", vim.log.levels.WARN)
    return false
  end

  local idx = math.max(1, math.min(index or #responses, #responses))
  state.conv_id = conv_id
  state.transcript_path = transcript_path
  state.responses = responses
  state.index = idx

  local buf = ensure_buffer()
  local win = open_in_window(buf)
  return render_current(win)
end

--- Открывает последний ответ из самого свежего диалога agy
---@param opts? table
---@return boolean
function M.open_last_response(opts)
  opts = opts or {}
  local transcripts = M.list_transcripts(opts.brain_dir)
  for _, t in ipairs(transcripts) do
    local responses = M.parse_transcript(t.path, t.conv_id)
    if #responses > 0 then
      return M.open_response(t.conv_id, t.path, responses, #responses)
    end
  end
  notify("Не найдено ответов agy", vim.log.levels.WARN)
  return false
end

--- Обновляет текущий диалог и переходит к последнему ответу
---@return boolean
function M.refresh()
  if state.transcript_path and vim.uv.fs_stat(state.transcript_path) then
    local responses = M.parse_transcript(state.transcript_path, state.conv_id)
    if #responses > 0 then
      state.responses = responses
      state.index = #responses
      local buf = ensure_buffer()
      local win = vim.fn.bufwinid(buf)
      if win == -1 or not vim.api.nvim_win_is_valid(win) then
        win = open_in_window(buf)
      end
      return render_current(win)
    end
  end
  return M.open_last_response()
end

--- Переход к предыдущему ответу в текущем диалоге
function M.prev_response()
  if #state.responses == 0 then
    notify("История ответов пуста", vim.log.levels.WARN)
    return false
  end
  if state.index <= 1 then
    notify("Это первый ответ в диалоге", vim.log.levels.WARN)
    return false
  end
  state.index = state.index - 1
  return render_current(vim.api.nvim_get_current_win())
end

--- Переход к следующему ответу в текущем диалоге
function M.next_response()
  if #state.responses == 0 then
    notify("История ответов пуста", vim.log.levels.WARN)
    return false
  end
  if state.index >= #state.responses then
    notify("Это последний ответ в диалоге", vim.log.levels.WARN)
    return false
  end
  state.index = state.index + 1
  return render_current(vim.api.nvim_get_current_win())
end

local function collect_recent_responses(opts)
  opts = opts or {}
  local max_convs = opts.max_conversations or 30
  local max_entries = opts.max_entries or 200
  local transcripts = M.list_transcripts(opts.brain_dir)
  local items = {}

  for i = 1, math.min(#transcripts, max_convs) do
    local t = transcripts[i]
    local responses = M.parse_transcript(t.path, t.conv_id)
    for _, resp in ipairs(responses) do
      table.insert(items, {
        step_index = resp.step_index,
        created_at = resp.created_at,
        model = resp.model,
        content = resp.content,
        prompt = resp.prompt,
        conv_id = resp.conv_id,
        transcript_path = resp.transcript_path,
        index_in_conv = resp.index_in_conv,
        total_in_conv = resp.total_in_conv,
        conv_responses = responses,
        mtime_sec = t.mtime_sec,
        mtime_nsec = t.mtime_nsec,
      })
    end
  end

  table.sort(items, function(a, b)
    if a.created_at ~= "" and b.created_at ~= "" and a.created_at ~= b.created_at then
      return a.created_at > b.created_at
    end
    if a.mtime_sec ~= b.mtime_sec then
      return a.mtime_sec > b.mtime_sec
    end
    if a.mtime_nsec ~= b.mtime_nsec then
      return a.mtime_nsec > b.mtime_nsec
    end
    return (a.step_index or 0) > (b.step_index or 0)
  end)

  if #items > max_entries then
    local capped = {}
    for i = 1, max_entries do
      capped[i] = items[i]
    end
    items = capped
  end

  return items
end

local function format_picker_item(item)
  local time_part = format_local_time(item.created_at, "%m-%d %H:%M")
  if time_part == "" then
    time_part = "-- --:--"
  end
  local snippet = (item.prompt and item.prompt ~= "") and item.prompt or first_nonempty_line(item.content)
  snippet = truncate_utf8(snippet:gsub("%s+", " "), 55)
  local short_id = (item.conv_id or ""):sub(1, 8)
  return string.format("[%s] #%d/%d · %s (%s)", time_part, item.index_in_conv, item.total_in_conv, snippet, short_id)
end

--- Открывает Telescope-список последних ответов agy (fallback: vim.ui.select)
---@param opts? table
function M.pick_response(opts)
  local items = collect_recent_responses(opts)
  if #items == 0 then
    notify("Не найдено ответов agy", vim.log.levels.WARN)
    return
  end

  local ok_pickers, pickers = pcall(require, "telescope.pickers")
  if not ok_pickers then
    vim.ui.select(items, {
      prompt = "Выберите ответ agy:",
      format_item = format_picker_item,
    }, function(choice)
      if not choice then
        return
      end
      M.open_response(choice.conv_id, choice.transcript_path, choice.conv_responses, choice.index_in_conv)
    end)
    return
  end

  local finders = require("telescope.finders")
  local conf = require("telescope.config").values
  local actions = require("telescope.actions")
  local action_state = require("telescope.actions.state")
  local previewers = require("telescope.previewers")

  pickers
    .new({}, {
      prompt_title = "Agy Responses (<CR>: open, <C-y>: copy)",
      finder = finders.new_table({
        results = items,
        entry_maker = function(item)
          local display = format_picker_item(item)
          local content_head = truncate_utf8((item.content or ""):gsub("%s+", " "), 200)
          return {
            value = item,
            display = display,
            ordinal = (item.prompt or "") .. " " .. content_head .. " " .. (item.conv_id or ""),
          }
        end,
      }),
      sorter = conf.generic_sorter({}),
      previewer = previewers.new_buffer_previewer({
        title = "Response",
        define_preview = function(self, entry)
          local resp = entry.value
          local normalized = (resp.content or ""):gsub("\r\n", "\n")
          local lines = vim.split(normalized, "\n", { plain = true })
          vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, lines)
          vim.bo[self.state.bufnr].filetype = "markdown"
          if self.state.winid and vim.api.nvim_win_is_valid(self.state.winid) then
            vim.wo[self.state.winid].wrap = true
            vim.wo[self.state.winid].linebreak = true
          end
        end,
      }),
      attach_mappings = function(prompt_bufnr, map_local)
        actions.select_default:replace(function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not entry or not entry.value then
            return
          end
          local item = entry.value
          M.open_response(item.conv_id, item.transcript_path, item.conv_responses, item.index_in_conv)
        end)

        map_local({ "i", "n" }, "<C-y>", function()
          local entry = action_state.get_selected_entry()
          actions.close(prompt_bufnr)
          if not entry or not entry.value then
            return
          end
          copy_to_clipboard(entry.value.content or "")
          notify("Ответ скопирован в буфер обмена")
        end)

        return true
      end,
    })
    :find()
end

function M._get_state()
  return state
end

return M
