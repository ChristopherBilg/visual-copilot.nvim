local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality
local request = require("visual-copilot.request")
local config = require("visual-copilot.config")

local T = new_set({ hooks = {
  pre_case = function()
    request.cancel_all()
  end,
} })

local function fake_handle(log, name)
  return {
    kill = function()
      log[#log + 1] = "kill:" .. name
    end,
  }
end

T["register/finish track count"] = function()
  eq(request.count(), 0)
  local id = request.register(fake_handle({}, "a"), {})
  eq(request.count(), 1)
  request.finish(id)
  eq(request.count(), 0)
end

T["cancel_all kills handles and runs cleanups"] = function()
  local log = {}
  request.register(fake_handle(log, "a"), {
    cleanup = function()
      log[#log + 1] = "clean:a"
    end,
  })
  request.register(fake_handle(log, "b"), {
    cleanup = function()
      log[#log + 1] = "clean:b"
    end,
  })
  request.cancel_all()
  eq(request.count(), 0)
  eq(#log, 4) -- two kills + two cleanups
end

T["can_start honors max_in_flight"] = function()
  eq(request.can_start(config.normalize({})), true) -- nil cap
  local cfg = config.normalize({ max_in_flight = 1 })
  request.register(fake_handle({}, "a"), {})
  eq(request.can_start(cfg), false)
end

return T
