local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality
local config = require("visual-copilot.config")

local T = new_set()

T["normalize defaults equal defaults"] = function()
  eq(config.normalize({}), config.defaults)
end

T["list options are replaced, not index-merged"] = function()
  local cfg = config.normalize({ ui = { spinner = { "a", "b", "c" } } })
  eq(cfg.ui.spinner, { "a", "b", "c" })
end

T["scalar overrides apply, others keep defaults"] = function()
  local cfg = config.normalize({ model = "gpt-5.2" })
  eq(cfg.model, "gpt-5.2")
  eq(cfg.timeout_ms, config.defaults.timeout_ms)
end

T["validate rejects bad values"] = function()
  eq((config.validate(config.normalize({ cmd = "" }))), false)
  eq((config.validate(config.normalize({ timeout_ms = 0 }))), false)
  eq((config.validate(config.normalize({ effort = "turbo" }))), false)
  eq((config.validate(config.normalize({ context = { max_bytes = 0 } }))), false)
  eq((config.validate(config.normalize({}))), true)
end

T["get returns defaults before setup"] = function()
  eq(config.get().cmd, "copilot")
end

return T
