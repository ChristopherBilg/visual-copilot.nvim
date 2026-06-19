local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality
local prompt = require("visual-copilot.prompt")

local T = new_set()

local function ctx(over)
  return vim.tbl_extend("force", {
    filetype = "lua",
    filepath = "/p/a.lua",
    filename = "a.lua",
    selection = "local x = 1",
    buffer = "local x = 1\nreturn x",
    prompt = "explain",
  }, over or {})
end

T["expand_vars replaces known, keeps unknown"] = function()
  eq(prompt.expand_vars("ft={filetype} u={unknown}", ctx()), "ft=lua u={unknown}")
end

T["compose includes selection and user prompt"] = function()
  local cfg = require("visual-copilot.config").normalize({})
  local text = prompt.compose(ctx(), cfg, "ask")
  eq(text:find("local x = 1", 1, true) ~= nil, true)
  eq(text:find("explain", 1, true) ~= nil, true)
end

T["compose injects global instructions (string and function)"] = function()
  local cfg = require("visual-copilot.config").normalize({ instructions = "BE TERSE {filetype}" })
  eq(prompt.compose(ctx(), cfg, "ask"):find("BE TERSE lua", 1, true) ~= nil, true)
  local cfg2 = require("visual-copilot.config").normalize({
    instructions = function(c)
      return "FN " .. c.filetype
    end,
  })
  eq(prompt.compose(ctx(), cfg2, "ask"):find("FN lua", 1, true) ~= nil, true)
end

T["compose reads prompt_file via injected reader"] = function()
  local cfg = require("visual-copilot.config").normalize({ prompt_file = "/fake.md" })
  local reader = function(_)
    return "FROM FILE {filename}"
  end
  eq(prompt.compose(ctx(), cfg, "ask", reader):find("FROM FILE a.lua", 1, true) ~= nil, true)
end

T["compose edit adds discipline; ask does not"] = function()
  local cfg = require("visual-copilot.config").normalize({})
  eq(prompt.compose(ctx(), cfg, "edit"):find("ONLY the replacement code", 1, true) ~= nil, true)
  eq(prompt.compose(ctx(), cfg, "ask"):find("ONLY the replacement code", 1, true), nil)
end

T["compose omits oversized buffer and flags it"] = function()
  local cfg = require("visual-copilot.config").normalize({ context = { max_bytes = 5 } })
  local text, info = prompt.compose(ctx({ buffer = "way too long to include" }), cfg, "ask")
  eq(info.buffer_omitted, true)
  eq(text:find("Full file for context", 1, true), nil)
end

T["strip_fences handles wrapping fence and plain text"] = function()
  eq(prompt.strip_fences("```lua\nlocal x = 1\n```"), "local x = 1")
  eq(prompt.strip_fences("```\nplain\n```"), "plain")
  eq(prompt.strip_fences("no fence here"), "no fence here")
  eq(prompt.strip_fences("  spaced  "), "spaced")
end

T["diff_stats and format_stats"] = function()
  local s = prompt.diff_stats("a\nb", "a\nb\nc\nd")
  eq(s.old_lines, 2)
  eq(s.new_lines, 4)
  eq(s.delta, 2)
  eq(prompt.format_stats(s), "2 → 4 lines (+2)")
  eq(prompt.format_stats(prompt.diff_stats("a\nb", "a")), "2 → 1 lines (-1)")
end

return T
