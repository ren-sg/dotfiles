-- ~/.config/nvim/lua/config/agy.lua
-- Двусторонний tmux-мост между Neovim и Antigravity CLI (agy)

local M = {}

local augroup_name = "agy_integration"

local state = {
  enabled = true,
  focus_on_send = false,
  register_socket = true,
  initialized = false,
}

local function notify(msg, level)
  vim.notify("[agy] " .. msg, level or vim.log.levels.INFO)
end

local function in_tmux()
  return vim.env.TMUX ~= nil and vim.env.TMUX ~= "" and vim.env.TMUX_PANE ~= nil and vim.env.TMUX_PANE ~= ""
end

local function run_cmd(cmd, opts)
  opts = opts or {}
  local res = vim
    .system(cmd, {
      text = true,
      stdin = opts.stdin,
    })
    :wait()
  return res.code == 0, res.stdout or "", res.stderr or ""
end

local function register_tmux_socket()
  if not state.register_socket or not in_tmux() then
    return
  end
  local server = vim.v.servername
  if not server or server == "" then
    return
  end
  vim.system({
    "tmux",
    "set-option",
    "-p",
    "-t",
    vim.env.TMUX_PANE,
    "@nvim_socket",
    server,
  }, { text = true })
end

local function unregister_tmux_socket(sync)
  if not in_tmux() then
    return
  end
  local cmd = {
    "tmux",
    "set-option",
    "-p",
    "-u",
    "-t",
    vim.env.TMUX_PANE,
    "@nvim_socket",
  }
  if sync then
    vim.fn.system(cmd)
  else
    vim.system(cmd, { text = true })
  end
end

local function normalize_path(path)
  if not path or path == "" then
    return ""
  end
  local norm = vim.fs.normalize(path)
  local real = vim.uv.fs_realpath(norm)
  return real and vim.fs.normalize(real) or norm
end

--- Форматирует ссылку @path или @path:L1-L2 относительно base_dir (cwd панели agy)
---@param abs_path string
---@param line1? integer
---@param line2? integer
---@param base_dir? string
---@return string
function M.format_ref(abs_path, line1, line2, base_dir)
  local norm_file = normalize_path(abs_path)
  local display_path = norm_file

  if base_dir and base_dir ~= "" then
    local norm_base = normalize_path(base_dir)
    if norm_base:sub(-1) ~= "/" then
      norm_base = norm_base .. "/"
    end
    if norm_file:sub(1, #norm_base) == norm_base then
      display_path = norm_file:sub(#norm_base + 1)
    end
  end

  local suffix = ""
  if line1 and line1 > 0 then
    if line2 and line2 > 0 and line2 ~= line1 then
      local l1, l2 = math.min(line1, line2), math.max(line1, line2)
      suffix = string.format(":%d-%d", l1, l2)
    else
      suffix = string.format(":%d", line1)
    end
  end

  return "@" .. display_path .. suffix
end

local function list_tmux_panes(scope_flag)
  local cmd = { "tmux", "list-panes" }
  if scope_flag then
    table.insert(cmd, scope_flag)
  end
  table.insert(cmd, "-F")
  table.insert(cmd, "#{pane_id}\t#{pane_current_command}\t#{pane_title}\t#{pane_current_path}\t#{window_name}")

  local ok, stdout = run_cmd(cmd)
  if not ok or stdout == "" then
    return {}
  end

  local panes = {}
  local cur_pane = vim.env.TMUX_PANE
  for line in stdout:gmatch("[^\r\n]+") do
    local id, command, title, cwd, win_name = line:match("^([^\t]+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t(.*)$")
    if id and id ~= cur_pane then
      local cmd_l = (command or ""):lower()
      local title_l = (title or ""):lower()
      if cmd_l == "agy" or cmd_l:find("antigravity", 1, true) or title_l:find("antigravity", 1, true) then
        table.insert(panes, {
          id = id,
          command = command,
          title = title,
          cwd = cwd,
          window = win_name,
        })
      end
    end
  end
  return panes
end

local function resolve_agy_pane(cb)
  if not in_tmux() then
    cb(nil)
    return
  end

  local panes = list_tmux_panes(nil)
  if #panes == 0 then
    panes = list_tmux_panes("-s")
  end

  if #panes == 0 then
    cb(nil)
  elseif #panes == 1 then
    cb(panes[1])
  else
    vim.ui.select(panes, {
      prompt = "Выберите tmux-панель agy:",
      format_item = function(item)
        return string.format("%s [%s] %s", item.id, item.window or "", item.cwd or "")
      end,
    }, function(choice)
      cb(choice)
    end)
  end
end

local function copy_to_clipboard(text)
  vim.fn.setreg("+", text)
  vim.fn.setreg('"', text)
end

local function focus_pane(pane_id)
  run_cmd({ "tmux", "select-window", "-t", pane_id })
  run_cmd({ "tmux", "select-pane", "-t", pane_id })
end

local function paste_to_pane(pane, text, focus)
  local ok_load, _, err_load = run_cmd({ "tmux", "load-buffer", "-b", "nvim_agy", "-" }, { stdin = text })
  if not ok_load then
    notify("Ошибка tmux load-buffer: " .. err_load, vim.log.levels.ERROR)
    return false
  end

  local ok_paste, _, err_paste = run_cmd({
    "tmux",
    "paste-buffer",
    "-p",
    "-d",
    "-b",
    "nvim_agy",
    "-t",
    pane.id,
  })
  if not ok_paste then
    notify("Ошибка tmux paste-buffer: " .. err_paste, vim.log.levels.ERROR)
    return false
  end

  if focus then
    focus_pane(pane.id)
  end
  return true
end

local function ensure_enabled()
  if not state.enabled then
    notify(
      "Интеграция отключена (:AgyToggle / <leader>at для включения)",
      vim.log.levels.WARN
    )
    return false
  end
  return true
end

local function truncate_for_cmdline(prefix, text)
  local first = (text or ""):gsub("\r\n", "\n"):gsub("\n.*", " ..."):gsub("%s+$", "")
  local prefix_width = vim.fn.strdisplaywidth("[agy] " .. prefix)
  local avail = math.max(16, math.min(60, (vim.o.columns or 80) - prefix_width - 12))
  if vim.fn.strchars(first) > avail then
    return vim.fn.strcharpart(first, 0, avail - 1) .. "…"
  end
  return first
end

local function dispatch(build_text, opts)
  opts = opts or {}
  if not ensure_enabled() then
    return
  end

  local should_focus = opts.focus
  if should_focus == nil then
    should_focus = state.focus_on_send
  end

  resolve_agy_pane(function(pane)
    local base_dir = pane and pane.cwd or vim.fn.getcwd()
    local text = build_text(base_dir)
    if not text or text == "" then
      return
    end

    if not pane then
      copy_to_clipboard(text)
      local prefix = "Панель agy не найдена — скопировано в буфер: "
      notify(prefix .. truncate_for_cmdline(prefix, text), vim.log.levels.WARN)
      return
    end

    if paste_to_pane(pane, text, should_focus) then
      local prefix = "Отправлено в agy (" .. pane.id .. "): "
      notify(prefix .. truncate_for_cmdline(prefix, text))
    end
  end)
end

local function get_current_file()
  local path = vim.api.nvim_buf_get_name(0)
  if path == "" or vim.bo.buftype ~= "" then
    notify("Текущий буфер не является файлом", vim.log.levels.WARN)
    return nil
  end
  return vim.fn.fnamemodify(path, ":p")
end

local function get_selection_lines()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    local l1 = vim.fn.line("v")
    local l2 = vim.fn.line(".")
    local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
    vim.api.nvim_feedkeys(esc, "nx", false)
    return math.min(l1, l2), math.max(l1, l2)
  end
  local cur = vim.fn.line(".")
  return cur, cur
end

local function get_selection_text()
  local mode = vim.fn.mode()
  if mode == "v" or mode == "V" or mode == "\22" then
    local lines = vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = mode })
    local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
    vim.api.nvim_feedkeys(esc, "nx", false)
    local text = table.concat(lines, "\n")
    if vim.trim(text) == "" then
      notify("Выделение пусто", vim.log.levels.WARN)
      return nil
    end
    if #lines > 1 then
      return text:sub(-1) == "\n" and text or (text .. "\n")
    end
    return text:match("%s$") and text or (text .. " ")
  end

  local text = vim.trim(vim.api.nvim_get_current_line())
  if text == "" then
    notify("Текущая строка пуста", vim.log.levels.WARN)
    return nil
  end
  return text .. " "
end

function M.is_enabled()
  return state.enabled
end

function M.enable(silent)
  state.enabled = true
  vim.g.agy_enabled = true
  register_tmux_socket()
  if not silent then
    notify("Интеграция включена")
  end
end

function M.disable(silent)
  state.enabled = false
  vim.g.agy_enabled = false
  unregister_tmux_socket(false)
  if not silent then
    notify("Интеграция отключена")
  end
end

function M.toggle()
  if state.enabled then
    M.disable(false)
  else
    M.enable(false)
  end
end

function M.status()
  local status_str = state.enabled and "ON" or "OFF"
  local sock = (state.enabled and in_tmux()) and (vim.v.servername or "none") or "unregistered"
  local panes = in_tmux() and list_tmux_panes(nil) or {}
  local pane_info = #panes > 0 and panes[1].id or "не найдена в окне"
  notify(string.format("Статус: %s | agy панель: %s | nvim socket: %s", status_str, pane_info, sock))
end

function M.send_file(opts)
  local path = get_current_file()
  if not path then
    return
  end
  dispatch(function(base_dir)
    return M.format_ref(path, nil, nil, base_dir) .. " "
  end, opts)
end

function M.send_selection(opts)
  if vim.b.agy_response == true then
    local text = get_selection_text()
    if not text then
      return
    end
    dispatch(function()
      return text
    end, opts)
    return
  end

  local path = get_current_file()
  if not path then
    return
  end
  local l1, l2 = get_selection_lines()
  dispatch(function(base_dir)
    return M.format_ref(path, l1, l2, base_dir) .. " "
  end, opts)
end

function M.send_path(abs_path, opts)
  if not abs_path or abs_path == "" then
    return
  end
  dispatch(function(base_dir)
    return M.format_ref(abs_path, nil, nil, base_dir) .. " "
  end, opts)
end

function M.send_buffers(opts)
  local seen = {}
  local files = {}
  for _, bufnr in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(bufnr) and vim.bo[bufnr].buflisted and vim.bo[bufnr].buftype == "" then
      local name = vim.api.nvim_buf_get_name(bufnr)
      if name ~= "" and not seen[name] then
        seen[name] = true
        table.insert(files, vim.fn.fnamemodify(name, ":p"))
      end
    end
  end

  if #files == 0 then
    notify("Нет открытых файловых буферов", vim.log.levels.WARN)
    return
  end

  dispatch(function(base_dir)
    local refs = {}
    for _, f in ipairs(files) do
      table.insert(refs, M.format_ref(f, nil, nil, base_dir))
    end
    return table.concat(refs, " ") .. " "
  end, opts)
end

function M.send_diagnostics(opts)
  local path = get_current_file()
  if not path then
    return
  end

  local diags = vim.diagnostic.get(0)
  if #diags == 0 then
    notify("В текущем файле нет LSP-диагностик")
    return
  end

  local sev_map = {
    [vim.diagnostic.severity.ERROR] = "ERROR",
    [vim.diagnostic.severity.WARN] = "WARN",
    [vim.diagnostic.severity.INFO] = "INFO",
    [vim.diagnostic.severity.HINT] = "HINT",
  }

  dispatch(function(base_dir)
    local lines = { M.format_ref(path, nil, nil, base_dir) .. " — LSP diagnostics:" }
    local limit = math.min(#diags, 20)
    for i = 1, limit do
      local d = diags[i]
      local sev = sev_map[d.severity] or "INFO"
      local msg = (d.message or ""):gsub("%s+", " ")
      table.insert(lines, string.format("- L%d [%s]: %s", (d.lnum or 0) + 1, sev, msg))
    end
    if #diags > limit then
      table.insert(lines, string.format("... и ещё %d", #diags - limit))
    end
    return table.concat(lines, "\n") .. "\n"
  end, opts)
end

function M.yank_ref()
  local path = get_current_file()
  if not path then
    return
  end
  local mode = vim.fn.mode()
  local l1, l2
  if mode == "v" or mode == "V" or mode == "\22" then
    l1, l2 = get_selection_lines()
  end
  local ref = M.format_ref(path, l1, l2, vim.fn.getcwd())
  copy_to_clipboard(ref)
  notify("Скопировано: " .. ref)
end

function M.open_or_focus()
  if not ensure_enabled() then
    return
  end
  if not in_tmux() then
    notify("Neovim запущен вне tmux", vim.log.levels.WARN)
    return
  end

  resolve_agy_pane(function(pane)
    if pane then
      focus_pane(pane.id)
      return
    end
    local cwd = vim.fn.getcwd()
    local ok, _, err = run_cmd({ "tmux", "split-window", "-h", "-c", cwd, "agy" })
    if not ok then
      notify("Не удалось запустить agy в tmux: " .. err, vim.log.levels.ERROR)
    end
  end)
end

local sidebar_ft = {
  NvimTree = true,
  aerial = true,
  qf = true,
  help = true,
  DiffviewFiles = true,
  NeogitStatus = true,
}

local function find_code_window()
  local cur = vim.api.nvim_get_current_win()
  local function is_code_win(win)
    if not vim.api.nvim_win_is_valid(win) then
      return false
    end
    local cfg = vim.api.nvim_win_get_config(win)
    if cfg.relative and cfg.relative ~= "" then
      return false
    end
    local buf = vim.api.nvim_win_get_buf(win)
    local ft = vim.bo[buf].filetype
    local bt = vim.bo[buf].buftype
    return (bt == "" or vim.b[buf].agy_response == true) and not sidebar_ft[ft]
  end

  if is_code_win(cur) then
    return cur
  end

  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if is_code_win(win) then
      return win
    end
  end

  return nil
end

M.find_code_window = find_code_window

function M.open_last_response(opts)
  return require("config.agy_response").open_last_response(opts)
end

function M.pick_response(opts)
  return require("config.agy_response").pick_response(opts)
end

local function resolve_open_path(path, buf)
  if not path or path == "" then
    return path
  end
  if path:sub(1, 2) == "~/" then
    path = vim.fn.expand("~") .. path:sub(2)
  end
  if vim.fn.isabsolutepath(path) == 1 then
    return normalize_path(path)
  end

  -- 1. Относительно каталога текущего открытого файлового буфера
  if buf and vim.api.nvim_buf_is_valid(buf) and vim.bo[buf].buftype == "" then
    local cur_name = vim.api.nvim_buf_get_name(buf)
    if cur_name ~= "" then
      local buf_dir = vim.fs.dirname(cur_name)
      if buf_dir and buf_dir ~= "" then
        local rel = vim.fs.normalize(buf_dir .. "/" .. path)
        local stat = vim.uv.fs_stat(rel)
        if stat and stat.type == "file" then
          return normalize_path(rel)
        end
      end
    end
  end

  -- 2. Относительно текущего cwd Neovim
  local cwd_rel = vim.fs.normalize(vim.fn.getcwd() .. "/" .. path)
  local cwd_stat = vim.uv.fs_stat(cwd_rel)
  if cwd_stat and cwd_stat.type == "file" then
    return normalize_path(cwd_rel)
  end

  return path
end

--- Открывает файл и переходит на указанную строку (вызывается из scripts/open-in-nvim.sh)
---@param path string
---@param line1? integer
---@param line2? integer
---@return boolean
function M.open_file(path, line1, line2)
  if not path or path == "" then
    return false
  end

  local target_win = find_code_window()
  if target_win then
    vim.api.nvim_set_current_win(target_win)
  else
    vim.cmd("vsplit")
  end

  local resolved = resolve_open_path(path, vim.api.nvim_get_current_buf())
  vim.cmd.edit(vim.fn.fnameescape(resolved))

  local lnum = tonumber(line1) or 0
  if lnum > 0 then
    local total = vim.api.nvim_buf_line_count(0)
    lnum = math.max(1, math.min(lnum, total))
    pcall(vim.api.nvim_win_set_cursor, 0, { lnum, 0 })
    pcall(vim.cmd, "normal! zvzz")
  end

  local l2 = tonumber(line2) or 0
  if l2 > lnum and lnum > 0 then
    notify(string.format("Открыт %s:%d-%d", vim.fn.fnamemodify(resolved, ":t"), lnum, l2))
  end

  return true
end

--- Безопасная обёртка для вызова из CLI через --remote-expr (без проблем с кавычками/пробелами)
function M.open_file_b64(b64_path, line1, line2)
  local ok, decoded = pcall(vim.base64.decode, b64_path)
  if not ok or not decoded then
    return false
  end
  return M.open_file(decoded, line1, line2)
end

function M.setup(opts)
  opts = opts or {}

  if opts.enabled ~= nil then
    state.enabled = opts.enabled
  elseif vim.g.agy_enabled ~= nil then
    state.enabled = vim.g.agy_enabled == true or vim.g.agy_enabled == 1
  end

  if opts.focus_on_send ~= nil then
    state.focus_on_send = opts.focus_on_send
  end

  if opts.register_socket ~= nil then
    state.register_socket = opts.register_socket
  end

  if not state.initialized then
    state.initialized = true

    vim.api.nvim_create_user_command("AgyEnable", function()
      M.enable(false)
    end, { desc = "Enable Antigravity CLI (agy) integration" })

    vim.api.nvim_create_user_command("AgyDisable", function()
      M.disable(false)
    end, { desc = "Disable Antigravity CLI (agy) integration" })

    vim.api.nvim_create_user_command("AgyToggle", function()
      M.toggle()
    end, { desc = "Toggle Antigravity CLI (agy) integration" })

    vim.api.nvim_create_user_command("AgyStatus", function()
      M.status()
    end, { desc = "Show Antigravity CLI (agy) integration status" })

    vim.api.nvim_create_user_command("AgyResponse", function()
      M.open_last_response()
    end, { desc = "Open latest Antigravity CLI (agy) response" })

    vim.api.nvim_create_user_command("AgyResponses", function()
      M.pick_response()
    end, { desc = "Pick Antigravity CLI (agy) response from history" })

    local grp = vim.api.nvim_create_augroup(augroup_name, { clear = true })
    vim.api.nvim_create_autocmd("VimLeavePre", {
      group = grp,
      callback = function()
        unregister_tmux_socket(true)
      end,
    })
  end

  if state.enabled then
    register_tmux_socket()
  else
    unregister_tmux_socket(false)
  end
end

return M
