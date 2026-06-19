local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality

local T = new_set()

T["plugin module loads"] = function()
  local ok = pcall(require, "visual-copilot")
  eq(ok, true)
end

return T
