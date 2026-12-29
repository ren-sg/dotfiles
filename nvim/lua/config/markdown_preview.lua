-- ~/.config/nvim/lua/config/markdown_preview.lua
-- Открытие Mermaid-диаграмм и изображений из Markdown во внешнем просмотрщике (loupe / xdg-open)

local M = {}

local function url_decode(str)
  return str:gsub("+", " "):gsub("%%(%x%x)", function(hex)
    return string.char(tonumber(hex, 16))
  end)
end

local function normalize_target(raw)
  if not raw or raw == "" then
    return nil
  end
  local target = vim.trim(raw)
  if target:sub(1, 1) == "<" then
    target = target:match("^<(.-)>") or target
  else
    target = target:match("^(%S+)") or target
  end
  if target == "" then
    return nil
  end
  return target
end

local function resolve_image(buf, raw)
  local target = normalize_target(raw)
  if not target then
    return nil
  end

  if target:match("^https?://") then
    return { kind = "url", target = target }
  end

  local decoded = url_decode(target)
  if vim.fn.isabsolutepath(decoded) == 1 then
    return { kind = "file", target = vim.fs.normalize(decoded) }
  end

  local buf_name = vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) or ""
  if buf_name ~= "" then
    local rel = vim.fs.normalize(vim.fs.dirname(buf_name) .. "/" .. decoded)
    if vim.fn.filereadable(rel) == 1 then
      return { kind = "file", target = rel }
    end
  end

  local cwd_rel = vim.fs.normalize(vim.fn.getcwd() .. "/" .. decoded)
  if vim.fn.filereadable(cwd_rel) == 1 then
    return { kind = "file", target = cwd_rel }
  end

  if buf_name ~= "" then
    return { kind = "file", target = vim.fs.normalize(vim.fs.dirname(buf_name) .. "/" .. decoded) }
  end
  return { kind = "file", target = cwd_rel }
end

local function collect_line_matches(line)
  local matches = {}

  -- Markdown image: ![alt](target "optional title")
  local pos = 1
  while true do
    local s, e, inner = line:find("!%[[^%]]*%]%(([^%)]+)%)", pos)
    if not s then
      break
    end
    table.insert(matches, { s = s, e = e, raw = inner })
    pos = e + 1
  end

  -- HTML image: <img ... src="target" ...> or src='target'
  pos = 1
  while true do
    local s, e, src = line:find('<img[^>]-src%s*=%s*"([^"]+)"', pos)
    if not s then
      break
    end
    table.insert(matches, { s = s, e = e, raw = src })
    pos = e + 1
  end
  pos = 1
  while true do
    local s, e, src = line:find("<img[^>]-src%s*=%s*'([^']+)'", pos)
    if not s then
      break
    end
    table.insert(matches, { s = s, e = e, raw = src })
    pos = e + 1
  end

  -- Obsidian wiki image: ![[target|optional alias]]
  pos = 1
  while true do
    local s, e, inner = line:find("!%[%[([^%]]+)%]%]", pos)
    if not s then
      break
    end
    local target = inner:match("^([^|]+)") or inner
    table.insert(matches, { s = s, e = e, raw = target })
    pos = e + 1
  end

  return matches
end

---@param buf number
---@param cursor_line number 1-indexed
---@param cursor_col number 0-indexed
---@return { kind: "mermaid", content: string } | { kind: "file"|"url", target: string } | nil
function M.find_target(buf, cursor_line, cursor_col)
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  local in_fence = false
  local fence_char = nil
  local fence_len = 0
  local fence_start = nil
  local fence_lang = nil

  for i, line in ipairs(lines) do
    if not in_fence then
      local marker, rest = line:match("^%s*([`~][`~][`~]+)%s*(.*)$")
      if marker then
        local first = marker:sub(1, 1)
        if marker == first:rep(#marker) then
          in_fence = true
          fence_char = first
          fence_len = #marker
          fence_start = i
          fence_lang = (rest:match("^(%S+)") or ""):lower()
        end
      end
    else
      local close_marker = line:match("^%s*(" .. fence_char .. "+)%s*$")
      if close_marker and #close_marker >= fence_len then
        if cursor_line >= fence_start and cursor_line <= i then
          if fence_lang == "mermaid" then
            local inner = {}
            for j = fence_start + 1, i - 1 do
              inner[#inner + 1] = lines[j]
            end
            return { kind = "mermaid", content = table.concat(inner, "\n") }
          end
          return nil
        end
        in_fence = false
        fence_char = nil
        fence_len = 0
        fence_start = nil
        fence_lang = nil
      end
    end
  end

  -- Inside an unclosed fenced block
  if in_fence and cursor_line >= fence_start then
    return nil
  end

  local line = lines[cursor_line]
  if not line then
    return nil
  end

  local matches = collect_line_matches(line)
  if #matches == 0 then
    return nil
  end

  local col1 = cursor_col + 1
  local chosen = matches[1]
  for _, m in ipairs(matches) do
    if col1 >= m.s and col1 <= m.e then
      chosen = m
      break
    end
  end

  return resolve_image(buf, chosen.raw)
end

local active_renders = {}

local function set_status(msg)
  if vim.fn.mode() == "c" then
    return
  end
  if msg and msg ~= "" then
    vim.api.nvim_echo({ { msg, "Comment" } }, false, {})
  else
    vim.api.nvim_echo({ { "", "Normal" } }, false, {})
  end
  pcall(vim.cmd, "redraw")
end

local function open_external(path)
  local viewer = vim.fn.executable("loupe") == 1 and "loupe" or "xdg-open"
  vim.system({ viewer, path }, { detach = true, stdin = false, stdout = false, stderr = false })
end

function M.open_under_cursor()
  local buf = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local target = M.find_target(buf, cursor[1], cursor[2])

  if not target then
    vim.notify("No Mermaid diagram or image under cursor", vim.log.levels.WARN)
    return
  end

  if target.kind == "mermaid" then
    if vim.fn.executable("mmdc") ~= 1 then
      vim.notify("mmdc is not installed (npm install -g @mermaid-js/mermaid-cli)", vim.log.levels.ERROR)
      return
    end

    local cache_dir = vim.fn.stdpath("cache") .. "/mermaid"
    vim.fn.mkdir(cache_dir, "p")

    local theme = vim.o.background == "light" and "neutral" or "dark"
    local bg = vim.o.background == "light" and "white" or "#1e1e2e"
    local hash = vim.fn.sha256(theme .. "\n" .. bg .. "\n" .. target.content):sub(1, 16)
    local mmd_path = cache_dir .. "/" .. hash .. ".mmd"
    local png_path = cache_dir .. "/" .. hash .. ".png"

    if vim.fn.filereadable(png_path) == 1 then
      open_external(png_path)
      return
    end

    if active_renders[hash] then
      set_status("Rendering Mermaid diagram...")
      return
    end

    local fd, err = io.open(mmd_path, "w")
    if not fd then
      vim.notify("Failed to write Mermaid temp file: " .. tostring(err), vim.log.levels.ERROR)
      return
    end
    fd:write(target.content)
    fd:close()

    active_renders[hash] = true
    set_status("Rendering Mermaid diagram...")
    vim.system(
      { "mmdc", "-i", mmd_path, "-o", png_path, "-t", theme, "-b", bg, "-s", "3" },
      { text = true },
      function(res)
        vim.schedule(function()
          active_renders[hash] = nil
          if res.code == 0 and vim.fn.filereadable(png_path) == 1 then
            set_status("")
            open_external(png_path)
          else
            set_status("")
            local err_line = vim.trim((res.stderr or ""):gsub("\r\n", "\n"):match("[^\n]+") or "")
            if vim.fn.strchars(err_line) > 80 then
              err_line = vim.fn.strcharpart(err_line, 0, 79) .. "…"
            end
            vim.notify("Mermaid render failed" .. (err_line ~= "" and (": " .. err_line) or ""), vim.log.levels.ERROR)
          end
        end)
      end
    )
    return
  end

  if target.kind == "url" then
    vim.ui.open(target.target)
    return
  end

  if vim.fn.filereadable(target.target) ~= 1 then
    vim.notify("Image file not found: " .. target.target, vim.log.levels.WARN)
    return
  end
  open_external(target.target)
end

local media_exts = {
  png = true,
  jpg = true,
  jpeg = true,
  gif = true,
  webp = true,
  svg = true,
  pdf = true,
}

local function find_ref_definition(buf, ref_key)
  local wanted = vim.trim(ref_key):lower()
  local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
  for _, line in ipairs(lines) do
    local key, url = line:match("^%s*%[([^%]]+)%]:%s*(%S+)")
    if key and vim.trim(key):lower() == wanted then
      return url
    end
  end
  return nil
end

local function collect_link_matches(buf, line)
  local matches = {}
  local covered = {}

  local function mark_covered(s, e)
    covered[#covered + 1] = { s = s, e = e }
  end

  local function is_covered(s, e)
    for _, span in ipairs(covered) do
      if s >= span.s and e <= span.e then
        return true
      end
    end
    return false
  end

  -- Inline Markdown link: [label](target "optional title")
  local pos = 1
  while true do
    local s, e, inner = line:find("%[[^%]]*%]%(([^%)]+)%)", pos)
    if not s then
      break
    end
    local target = normalize_target(inner)
    if target then
      matches[#matches + 1] = { s = s, e = e, raw = target }
      mark_covered(s, e)
    end
    pos = e + 1
  end

  -- Reference Markdown link: [label][ref]
  pos = 1
  while true do
    local s, e, ref = line:find("%[[^%]]*%]%[([^%]]+)%]", pos)
    if not s then
      break
    end
    if not is_covered(s, e) then
      local url = find_ref_definition(buf, ref)
      if url then
        matches[#matches + 1] = { s = s, e = e, raw = url }
        mark_covered(s, e)
      end
    end
    pos = e + 1
  end

  -- Autolink: <https://...>
  pos = 1
  while true do
    local s, e, url = line:find("<(https?://[^>]+)>", pos)
    if not s then
      break
    end
    if not is_covered(s, e) then
      matches[#matches + 1] = { s = s, e = e, raw = url }
      mark_covered(s, e)
    end
    pos = e + 1
  end

  -- Bare URL: https://...
  pos = 1
  while true do
    local s, e, url = line:find("(https?://[^%s<>%]%)]+)", pos)
    if not s then
      break
    end
    if not is_covered(s, e) then
      local trimmed = url:gsub("[.,;:!?]+$", "")
      local end_pos = s + #trimmed - 1
      matches[#matches + 1] = { s = s, e = end_pos, raw = trimmed }
      mark_covered(s, end_pos)
    end
    pos = e + 1
  end

  return matches
end

local function parse_local_link(buf, raw)
  local is_file_uri = raw:match("^file://") ~= nil
  local path = raw:gsub("^file://", "")
  local line_num = nil

  -- Parse optional #L20-L21, #L20, #20, or ignore non-numeric #heading
  local base, frag = path:match("^(.-)#(.*)$")
  if base and frag then
    path = base
    local num = frag:match("^[Ll]?(%d+)")
    if num then
      line_num = tonumber(num)
    end
  end

  -- Parse optional :20 suffix (only when not a Windows drive letter)
  if not line_num then
    local colon_path, colon_num = path:match("^(.+):(%d+)$")
    if colon_path and colon_num then
      path = colon_path
      line_num = tonumber(colon_num)
    end
  end

  if path == "" then
    return nil
  end

  local decoded = url_decode(path)
  if decoded:sub(1, 2) == "~/" then
    decoded = vim.fn.expand("~") .. decoded:sub(2)
  end
  local resolved
  if is_file_uri or vim.fn.isabsolutepath(decoded) == 1 then
    resolved = vim.fs.normalize(decoded)
  else
    local buf_name = vim.bo[buf].buftype == "" and vim.api.nvim_buf_get_name(buf) or ""
    local buf_dir = buf_name ~= "" and vim.fs.dirname(buf_name) or ""
    if buf_dir ~= "" then
      local rel = vim.fs.normalize(buf_dir .. "/" .. decoded)
      if vim.fn.filereadable(rel) == 1 then
        resolved = rel
      end
    end
    if not resolved then
      local cwd_rel = vim.fs.normalize(vim.fn.getcwd() .. "/" .. decoded)
      if vim.fn.filereadable(cwd_rel) == 1 then
        resolved = cwd_rel
      elseif buf_dir ~= "" then
        resolved = vim.fs.normalize(buf_dir .. "/" .. decoded)
      else
        resolved = cwd_rel
      end
    end
  end

  return { kind = "file", target = resolved, line = line_num }
end

local function find_bare_path_under_cursor(buf, line, col1)
  if col1 < 1 or col1 > #line then
    return nil
  end
  local char_pat = "[%w%._/%-~:@#+-]"
  if not line:sub(col1, col1):match(char_pat) then
    return nil
  end

  local s = col1
  while s > 1 and line:sub(s - 1, s - 1):match(char_pat) do
    s = s - 1
  end
  local e = col1
  while e < #line and line:sub(e + 1, e + 1):match(char_pat) do
    e = e + 1
  end

  local candidate = line:sub(s, e):gsub("[.,;:)%]]+$", "")
  if candidate == "" or (not candidate:find("/", 1, true) and not candidate:find(".", 1, true)) then
    return nil
  end

  local parsed = parse_local_link(buf, candidate)
  if parsed and vim.fn.filereadable(parsed.target) == 1 then
    return parsed
  end
  return nil
end

---@param buf number
---@param cursor_line number 1-indexed
---@param cursor_col number 0-indexed
---@return { kind: "url", target: string } | { kind: "file", target: string, line: number|nil } | nil
function M.find_link(buf, cursor_line, cursor_col)
  local line = vim.api.nvim_buf_get_lines(buf, cursor_line - 1, cursor_line, false)[1]
  if not line then
    return nil
  end

  local matches = collect_link_matches(buf, line)
  local col1 = cursor_col + 1
  local chosen = nil
  for _, m in ipairs(matches) do
    if col1 >= m.s and col1 <= m.e then
      chosen = m
      break
    end
  end

  if not chosen then
    local bare = find_bare_path_under_cursor(buf, line, col1)
    if bare then
      return bare
    end
    chosen = matches[1]
  end

  if not chosen then
    return nil
  end

  local raw = chosen.raw
  if raw:match("^https?://") then
    return { kind = "url", target = raw }
  end

  return parse_local_link(buf, raw)
end

function M.open_link_under_cursor()
  local buf = vim.api.nvim_get_current_buf()
  local cursor = vim.api.nvim_win_get_cursor(0)
  local link = M.find_link(buf, cursor[1], cursor[2])

  if not link then
    vim.notify("No link under cursor", vim.log.levels.WARN)
    return
  end

  if link.kind == "url" then
    vim.ui.open(link.target)
    return
  end

  local ext = vim.fn.fnamemodify(link.target, ":e"):lower()
  if media_exts[ext] then
    if vim.fn.filereadable(link.target) ~= 1 then
      vim.notify("File not found: " .. link.target, vim.log.levels.WARN)
      return
    end
    open_external(link.target)
    return
  end

  if vim.fn.filereadable(link.target) ~= 1 then
    vim.notify("File not found: " .. link.target, vim.log.levels.WARN)
    return
  end

  vim.cmd.edit(vim.fn.fnameescape(link.target))
  if link.line then
    local last = vim.api.nvim_buf_line_count(0)
    local target_line = math.min(math.max(link.line, 1), last)
    vim.api.nvim_win_set_cursor(0, { target_line, 0 })
    vim.cmd("normal! zvzz")
  end
end

return M
