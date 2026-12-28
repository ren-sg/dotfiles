-- ~/.config/nvim/lua/config/project_ignore.lua
-- Поддержка проектного .ignore (синтаксис .gitignore) для nvim-tree.lua.
-- При наличии .ignore его правила перекрывают .gitignore (как rg --no-ignore-vcs).

local M = {}

local uv = vim.uv or vim.loop

local ROOT_CACHE_TTL_NS = 500 * 1e6 -- 500 ms
local STAT_CHECK_TTL_NS = 200 * 1e6 -- 200 ms

---@class ProjectIgnoreRule
---@field negated boolean
---@field dir_only boolean
---@field anchored boolean
---@field segments string[]|nil -- сегменты для anchored правил ("**" или "^...$")
---@field pattern string|nil -- Lua-паттерн для unanchored правил (basename)

---@class ProjectIgnoreRootEntry
---@field root string|nil
---@field ignore_path string|nil
---@field checked_at number

---@class ProjectIgnoreRulesEntry
---@field mtime_sec integer
---@field mtime_nsec integer
---@field size integer
---@field checked_at number
---@field rules ProjectIgnoreRule[]

---@type table<string, ProjectIgnoreRootEntry>
local root_cache = {}
---@type table<string, ProjectIgnoreRulesEntry>
local rules_cache = {}

---Убрать хвостовой "/" (кроме корня "/")
---@param path string
---@return string
local function strip_trailing_slash(path)
  if #path > 1 and path:sub(-1) == "/" then
    return path:gsub("/+$", "")
  end
  return path
end

---Нормализовать директорию через fs_realpath
---@param dir string
---@return string
local function normalize_dir(dir)
  if not dir or dir == "" then
    return ""
  end
  local real = uv.fs_realpath(dir)
  return strip_trailing_slash(real or dir)
end

---Экранировать один символ для Lua-паттерна
---@param ch string
---@return string
local function escape_lua_pattern_char(ch)
  return (ch:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1"))
end

---Скомпилировать один glob-сегмент в Lua-паттерн "^...$"
---@param seg string
---@return string
local function compile_segment(seg)
  local out = { "^" }
  local i = 1
  local len = #seg

  while i <= len do
    local ch = seg:sub(i, i)
    if ch == "\\" and i < len then
      table.insert(out, escape_lua_pattern_char(seg:sub(i + 1, i + 1)))
      i = i + 2
    elseif ch == "*" then
      -- Схлопываем подряд идущие '*' (включая '**' внутри сегмента)
      while i <= len and seg:sub(i, i) == "*" do
        i = i + 1
      end
      table.insert(out, ".*")
    elseif ch == "?" then
      table.insert(out, ".")
      i = i + 1
    elseif ch == "[" then
      local j = i + 1
      local negated = false
      if j <= len and (seg:sub(j, j) == "!" or seg:sub(j, j) == "^") then
        negated = true
        j = j + 1
      end
      local cls = {}
      local closed = false
      local first = true
      while j <= len do
        local c = seg:sub(j, j)
        if c == "]" and not first then
          closed = true
          break
        elseif c == "\\" and j < len then
          local next_c = seg:sub(j + 1, j + 1)
          if next_c == "%" or next_c == "]" or next_c == "-" or next_c == "^" then
            table.insert(cls, "%" .. next_c)
          else
            table.insert(cls, next_c)
          end
          j = j + 2
        elseif c == "%" then
          table.insert(cls, "%%")
          j = j + 1
        elseif c == "^" and first then
          table.insert(cls, "%^")
          j = j + 1
        else
          table.insert(cls, c)
          j = j + 1
        end
        first = false
      end
      if closed then
        table.insert(out, "[" .. (negated and "^" or "") .. table.concat(cls) .. "]")
        i = j + 1
      else
        table.insert(out, "%[")
        i = i + 1
      end
    else
      table.insert(out, escape_lua_pattern_char(ch))
      i = i + 1
    end
  end

  table.insert(out, "$")
  return table.concat(out)
end

---Обрезать хвостовые неэкранированные пробелы
---@param line string
---@return string
local function trim_trailing_spaces(line)
  local i = #line
  while i > 0 do
    local ch = line:sub(i, i)
    if ch == " " or ch == "\t" then
      local bs = 0
      local j = i - 1
      while j > 0 and line:sub(j, j) == "\\" do
        bs = bs + 1
        j = j - 1
      end
      if bs % 2 == 1 then
        break
      end
      i = i - 1
    else
      break
    end
  end
  return line:sub(1, i)
end

---Разобрать одну строку .ignore в правило
---@param raw_line string
---@return ProjectIgnoreRule|nil
local function parse_line(raw_line)
  local line = raw_line:gsub("\r$", "")
  line = trim_trailing_spaces(line)

  if line == "" then
    return nil
  end

  -- Комментарии (но не экранированный "\#")
  if line:sub(1, 1) == "#" then
    return nil
  end

  local negated = false
  if line:sub(1, 1) == "!" then
    negated = true
    line = line:sub(2)
  end

  -- Снять ведущее экранирование "\#" или "\!"
  if line:sub(1, 2) == "\\#" or line:sub(1, 2) == "\\!" then
    line = line:sub(2)
  end

  if line == "" then
    return nil
  end

  local dir_only = false
  if line:sub(-1) == "/" then
    dir_only = true
    line = line:gsub("/+$", "")
  end

  if line == "" then
    return nil
  end

  local anchored = false
  if line:sub(1, 1) == "/" then
    anchored = true
    line = line:gsub("^/+", "")
  elseif line:find("/", 1, true) then
    anchored = true
  end

  if line == "" then
    return nil
  end

  if not anchored then
    return {
      negated = negated,
      dir_only = dir_only,
      anchored = false,
      pattern = compile_segment(line),
    }
  end

  local segments = {}
  for seg in line:gmatch("[^/]+") do
    if seg == "**" then
      if segments[#segments] ~= "**" then
        table.insert(segments, "**")
      end
    else
      table.insert(segments, compile_segment(seg))
    end
  end

  if #segments == 0 then
    return nil
  end

  return {
    negated = negated,
    dir_only = dir_only,
    anchored = true,
    segments = segments,
  }
end

---Прочитать и распарсить файл .ignore
---@param ignore_path string
---@return ProjectIgnoreRule[]
local function parse_ignore_file(ignore_path)
  local rules = {}
  local file = io.open(ignore_path, "r")
  if not file then
    return rules
  end
  for line in file:lines() do
    local rule = parse_line(line)
    if rule then
      table.insert(rules, rule)
    end
  end
  file:close()
  return rules
end

---Получить актуальные правила из кэша (с проверкой mtime/size)
---@param ignore_path string
---@return ProjectIgnoreRule[]
local function get_rules(ignore_path)
  local now = uv.hrtime()
  local cached = rules_cache[ignore_path]
  if cached and (now - cached.checked_at) < STAT_CHECK_TTL_NS then
    return cached.rules
  end

  local stat = uv.fs_stat(ignore_path)
  if not stat then
    rules_cache[ignore_path] = nil
    return {}
  end

  local mtime_sec = stat.mtime and stat.mtime.sec or 0
  local mtime_nsec = stat.mtime and stat.mtime.nsec or 0
  local size = stat.size or 0

  if cached and cached.mtime_sec == mtime_sec and cached.mtime_nsec == mtime_nsec and cached.size == size then
    cached.checked_at = now
    return cached.rules
  end

  local rules = parse_ignore_file(ignore_path)
  rules_cache[ignore_path] = {
    mtime_sec = mtime_sec,
    mtime_nsec = mtime_nsec,
    size = size,
    checked_at = now,
    rules = rules,
  }
  return rules
end

---Рекурсивно сопоставить сегменты правила (с поддержкой "**") с сегментами пути
---@param pat_segs string[]
---@param path_segs string[]
---@param pi integer
---@param si integer
---@return boolean
local function match_segments(pat_segs, path_segs, pi, si)
  local plen = #pat_segs
  local slen = #path_segs

  if pi > plen then
    return si > slen
  end

  local pat = pat_segs[pi]
  if pat == "**" then
    -- "**" матчит 0 или более сегментов
    if pi == plen then
      return true
    end
    for next_si = si, slen + 1 do
      if match_segments(pat_segs, path_segs, pi + 1, next_si) then
        return true
      end
    end
    return false
  end

  if si > slen then
    return false
  end

  if path_segs[si]:match(pat) then
    return match_segments(pat_segs, path_segs, pi + 1, si + 1)
  end

  return false
end

---Прогнать все правила для конкретного пути (списка сегментов)
---@param rules ProjectIgnoreRule[]
---@param parts string[]
---@param is_dir boolean
---@return boolean
local function eval_rules(rules, parts, is_dir)
  local ignored = false
  local basename = parts[#parts]

  for _, rule in ipairs(rules) do
    if not rule.dir_only or is_dir then
      local matched = false
      if rule.anchored then
        matched = match_segments(rule.segments, parts, 1, 1)
      else
        matched = basename:match(rule.pattern) ~= nil
      end
      if matched then
        ignored = not rule.negated
      end
    end
  end

  return ignored
end

---Сбросить кэш поиска корня .ignore и таймеры проверки mtime правил
function M.invalidate()
  root_cache = {}
  for _, entry in pairs(rules_cache) do
    entry.checked_at = 0
  end
end

---Найти ближайший корень проекта с файлом .ignore, поднимаясь от start_dir
---@param start_dir? string
---@return string|nil root
---@return string|nil ignore_path
function M.find_ignore_root(start_dir)
  local dir = normalize_dir(start_dir or uv.cwd() or "")
  if dir == "" then
    return nil, nil
  end

  local now = uv.hrtime()
  local cached = root_cache[dir]
  if cached and (now - cached.checked_at) < ROOT_CACHE_TTL_NS then
    return cached.root, cached.ignore_path
  end

  local home = normalize_dir(uv.os_homedir() or "")
  local cur = dir
  local found_root = nil
  local found_ignore = nil

  while true do
    local candidate = (cur == "/" and "/.ignore") or (cur .. "/.ignore")
    local st = uv.fs_stat(candidate)
    if st and st.type == "file" then
      found_root = cur
      found_ignore = candidate
      break
    end

    local git_candidate = (cur == "/" and "/.git") or (cur .. "/.git")
    if uv.fs_stat(git_candidate) then
      break
    end

    if cur == "/" or (home ~= "" and cur == home) then
      break
    end

    local parent = strip_trailing_slash(vim.fs.dirname(cur))
    if parent == cur or parent == "" then
      break
    end
    cur = parent
  end

  root_cache[dir] = {
    root = found_root,
    ignore_path = found_ignore,
    checked_at = now,
  }
  return found_root, found_ignore
end

---Проверить, есть ли файл .ignore для проекта
---@param start_dir? string
---@return boolean
function M.has_ignore(start_dir)
  local root = M.find_ignore_root(start_dir)
  return root ~= nil
end

---Проверить, игнорируется ли абсолютный путь по правилам .ignore
---@param abs_path string
---@param is_dir boolean
---@param root_hint? string
---@return boolean
function M.is_ignored(abs_path, is_dir, root_hint)
  local hint = root_hint or vim.fs.dirname(abs_path)
  local root, ignore_path = M.find_ignore_root(hint)
  if not root or not ignore_path then
    return false
  end

  local prefix = (root == "/" and "/") or (root .. "/")
  if abs_path:sub(1, #prefix) ~= prefix then
    return false
  end

  local rel_path = strip_trailing_slash(abs_path:sub(#prefix + 1))
  if rel_path == "" then
    return false
  end

  local parts = {}
  for seg in rel_path:gmatch("[^/]+") do
    table.insert(parts, seg)
  end
  if #parts == 0 then
    return false
  end

  local rules = get_rules(ignore_path)
  if #rules == 0 then
    return false
  end

  -- Проверка предков (gitignore-семантика): если предок проигнорирован, потомки тоже
  local ancestor = {}
  for i = 1, #parts - 1 do
    ancestor[i] = parts[i]
    if eval_rules(rules, ancestor, true) then
      return true
    end
  end

  return eval_rules(rules, parts, is_dir)
end

---Адаптер для nvim-tree filters.custom
---@param abs_path string
---@return boolean
function M.nvim_tree_filter(abs_path)
  local is_dir = false
  local stat = uv.fs_lstat(abs_path)
  if stat then
    if stat.type == "directory" then
      is_dir = true
    elseif stat.type == "link" then
      local target = uv.fs_stat(abs_path)
      is_dir = target ~= nil and target.type == "directory"
    end
  end
  return M.is_ignored(abs_path, is_dir)
end

return M
