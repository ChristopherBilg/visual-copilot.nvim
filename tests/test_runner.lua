local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality
local runner = require("visual-copilot.runner")
local config = require("visual-copilot.config")

local T = new_set()

local function has(argv, v)
  return vim.tbl_contains(argv, v)
end

T["build_argv has base + sandbox flags"] = function()
  local argv = runner.build_argv(config.normalize({}), "PROMPT", "ask")
  eq(argv[1], "copilot")
  eq(has(argv, "-p"), true)
  eq(has(argv, "PROMPT"), true)
  eq(has(argv, "-s"), true)
  eq(has(argv, "--no-color"), true)
  eq(has(argv, "--no-ask-user"), true)
  eq(has(argv, "--no-auto-update"), true)
  eq(has(argv, "--no-custom-instructions"), true)
  eq(has(argv, "--deny-tool"), true)
end

T["build_argv omits model when auto, includes when set"] = function()
  eq(has(runner.build_argv(config.normalize({}), "P", "ask"), "--model"), false)
  local argv = runner.build_argv(config.normalize({ model = "gpt-5.2" }), "P", "ask")
  eq(has(argv, "--model"), true)
  eq(has(argv, "gpt-5.2"), true)
end

T["build_argv prefers per-feature model and appends extra_args last"] = function()
  local cfg = config.normalize({ model = "a", edit = { model = "b" }, extra_args = { "--xyz" } })
  local argv = runner.build_argv(cfg, "P", "edit")
  eq(has(argv, "b"), true)
  eq(argv[#argv], "--xyz")
end

T["spawn dispatches success and error via injected system"] = function()
  local cfg = config.normalize({})
  local got
  local fake_ok = function(_argv, _opts, cb)
    cb({ code = 0, stdout = "answer", stderr = "" })
    return { kill = function() end }
  end
  runner.spawn(cfg, { "copilot" }, function(r)
    got = r
  end, fake_ok)
  vim.wait(200, function()
    return got ~= nil
  end)
  eq(got.ok, true)
  eq(got.output, "answer")

  got = nil
  local fake_err = function(_argv, _opts, cb)
    cb({ code = 1, stdout = "", stderr = "boom" })
    return { kill = function() end }
  end
  runner.spawn(cfg, { "copilot" }, function(r)
    got = r
  end, fake_err)
  vim.wait(200, function()
    return got ~= nil
  end)
  eq(got.ok, false)
  eq(got.error, "boom")
end

return T
