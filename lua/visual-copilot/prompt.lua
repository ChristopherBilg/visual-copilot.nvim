local M = {}

local EDIT_DISCIPLINE = "You are editing a code selection. Output ONLY the replacement "
  .. "code. Do not include explanations, commentary, or markdown code fences."

-- Read a file's contents, nil on any failure. IO; injectable into compose.
function M.read_file(path)
  if type(path) ~= "string" or path == "" then
    return nil
  end
  local fd = io.open(path, "r")
  if not fd then
    return nil
  end
  local content = fd:read("*a")
  fd:close()
  return content
end

-- Expand {filetype}/{filepath}/{filename}/{selection}/{buffer}. Unknown tokens
-- are left intact. Pure.
function M.expand_vars(text, ctx)
  if type(text) ~= "string" then
    return text
  end
  local map = {
    filetype = ctx.filetype or "",
    filepath = ctx.filepath or "",
    filename = ctx.filename or "",
    selection = ctx.selection or "",
    buffer = ctx.buffer or "",
  }
  return (text:gsub("{(%w+)}", function(name)
    return map[name]
  end))
end

local function resolve_instructions(spec, ctx)
  if type(spec) == "function" then
    spec = spec(ctx)
  end
  if type(spec) == "table" then
    spec = table.concat(spec, "\n")
  end
  if type(spec) ~= "string" or spec == "" then
    return nil
  end
  return M.expand_vars(spec, ctx)
end

-- Compose the full prompt for `feature` ("ask"|"edit"). Returns (text, info)
-- where info.buffer_omitted indicates the buffer exceeded cfg.context.max_bytes.
-- `reader` (defaults to M.read_file) reads prompt_file paths. Pure given reader.
function M.compose(ctx, cfg, feature, reader)
  reader = reader or M.read_file
  local parts = {}
  local function add(s)
    if s ~= nil and s ~= "" then
      parts[#parts + 1] = s
    end
  end

  if cfg.prompt_file then
    local f = reader(cfg.prompt_file)
    add(f and M.expand_vars(f, ctx) or nil)
  end
  add(resolve_instructions(cfg.instructions, ctx))

  local fcfg = cfg[feature] or {}
  if fcfg.prompt_file then
    local f = reader(fcfg.prompt_file)
    add(f and M.expand_vars(f, ctx) or nil)
  end
  add(resolve_instructions(fcfg.instructions, ctx))

  if feature == "edit" then
    add(EDIT_DISCIPLINE)
  end

  add(string.format("File: %s (%s)", ctx.filename ~= "" and ctx.filename or "[no name]", ctx.filetype or "unknown"))
  local info = { buffer_omitted = false }
  if cfg.context.include_buffer and ctx.buffer and ctx.buffer ~= "" then
    if #ctx.buffer <= cfg.context.max_bytes then
      add("Full file for context:\n```\n" .. ctx.buffer .. "\n```")
    else
      info.buffer_omitted = true
    end
  end
  add("Selected code:\n```\n" .. (ctx.selection or "") .. "\n```")

  add(ctx.prompt or "")

  return table.concat(parts, "\n\n"), info
end

-- Strip a single wrapping markdown code fence (```lang ... ```), then trim. Pure.
function M.strip_fences(text)
  if type(text) ~= "string" then
    return ""
  end
  local s = text:gsub("^%s+", ""):gsub("%s+$", "")
  if s:match("^```") then
    s = s:gsub("^```[%w%-%+%.]*\n", "")
    s = s:gsub("\n?```%s*$", "")
  end
  return s
end

-- Line-count delta between old and new text. Pure.
function M.diff_stats(old, new)
  local function nlines(s)
    if s == nil or s == "" then
      return 0
    end
    local _, n = s:gsub("\n", "")
    return n + 1
  end
  local o, nn = nlines(old), nlines(new)
  return { old_lines = o, new_lines = nn, delta = nn - o }
end

function M.format_stats(stats)
  local sign
  if stats.delta > 0 then
    sign = "+" .. stats.delta
  elseif stats.delta < 0 then
    sign = tostring(stats.delta)
  else
    sign = "±0"
  end
  return string.format("%d → %d lines (%s)", stats.old_lines, stats.new_lines, sign)
end

return M
