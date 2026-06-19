local M = {}

-- Tools the model may never use, so each request is a pure text transform (no
-- file writes, no shell). Verified against Copilot CLI v1.0.63 (Task 3, Step 1).
local DENY_TOOLS = { "write", "shell" }

-- Build the sandboxed copilot argv for a composed prompt. Pure (no IO).
function M.build_argv(cfg, prompt, feature)
  local argv = {
    cfg.cmd,
    "-p",
    prompt,
    "-s",
    "--no-color",
    "--no-ask-user",
    "--no-auto-update",
    "--no-custom-instructions",
  }
  for _, t in ipairs(DENY_TOOLS) do
    argv[#argv + 1] = "--deny-tool"
    argv[#argv + 1] = t
  end
  local model = (cfg[feature] and cfg[feature].model) or cfg.model
  if model and model ~= "auto" then
    argv[#argv + 1] = "--model"
    argv[#argv + 1] = model
  end
  if cfg.effort then
    argv[#argv + 1] = "--effort"
    argv[#argv + 1] = cfg.effort
  end
  for _, a in ipairs(cfg.extra_args or {}) do
    argv[#argv + 1] = a
  end
  return argv
end

-- Spawn copilot. Calls on_done({ ok, output } | { ok=false, error }) on the main
-- loop. `system` is injectable for tests (defaults to vim.system). Returns the
-- vim.system handle (supports :kill for cancellation).
function M.spawn(cfg, argv, on_done, system)
  system = system or vim.system
  return system(argv, { text = true, timeout = cfg.timeout_ms }, function(obj)
    vim.schedule(function()
      if obj.code == 0 and obj.stdout and obj.stdout:match("%S") then
        on_done({ ok = true, output = obj.stdout })
      else
        local err = (obj.stderr and obj.stderr ~= "" and obj.stderr)
          or (obj.stdout and obj.stdout ~= "" and obj.stdout)
          or ("copilot exited with code " .. tostring(obj.code))
        on_done({ ok = false, error = vim.trim(err) })
      end
    end)
  end)
end

return M
