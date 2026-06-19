local M = {}

local COMMANDS = { "CopilotAsk", "CopilotEdit", "CopilotCancelInFlight" }
local HL = { "VisualCopilotPending", "VisualCopilotDone", "VisualCopilotError" }
local API = { "setup", "ask", "edit", "cancel_all" }

function M.check()
  local h = vim.health
  h.start("visual-copilot: environment")
  if vim.fn.has("nvim-0.11") == 1 then
    h.ok("Neovim >= 0.11")
  else
    h.error("Requires Neovim 0.11+")
  end
  if vim.system then
    h.ok("vim.system available")
  else
    h.error("vim.system missing")
  end

  local cfg = require("visual-copilot.config").get()

  h.start("visual-copilot: copilot CLI")
  if vim.fn.executable(cfg.cmd) == 1 then
    local out = vim.fn.system({ cfg.cmd, "--version" })
    h.ok("'" .. cfg.cmd .. "' on PATH: " .. vim.trim(out))
    h.info("Verify policy access: " .. cfg.cmd .. ' -p "Reply with exactly one word: pong" -s --no-color')
  else
    h.error("'" .. cfg.cmd .. "' not found on PATH")
  end

  h.start("visual-copilot: configuration")
  local ok, err = require("visual-copilot.config").validate(cfg)
  if ok then
    h.ok("config valid")
  else
    h.error("config invalid: " .. tostring(err))
  end
  if cfg.prompt_file then
    if require("visual-copilot.prompt").read_file(cfg.prompt_file) then
      h.ok("prompt_file readable: " .. cfg.prompt_file)
    else
      h.warn("prompt_file not readable: " .. cfg.prompt_file)
    end
  end

  h.start("visual-copilot: wiring")
  if vim.g.loaded_visual_copilot then
    h.ok("plugin/visual-copilot.lua loaded")
  else
    h.warn("plugin not loaded; commands unavailable")
  end
  for _, c in ipairs(COMMANDS) do
    if vim.fn.exists(":" .. c) == 2 then
      h.ok(":" .. c .. " registered")
    else
      h.warn(":" .. c .. " not registered")
    end
  end
  h.info("Note: :Copilot (copilot.lua) is a different command; no collision.")
  for _, g in ipairs(HL) do
    local hl = vim.api.nvim_get_hl(0, { name = g })
    if hl and next(hl) ~= nil then
      h.ok(g .. " defined")
    else
      h.warn(g .. " not defined")
    end
  end

  h.start("visual-copilot: module")
  local mod = require("visual-copilot")
  local missing = {}
  for _, fn in ipairs(API) do
    if type(mod[fn]) ~= "function" then
      missing[#missing + 1] = fn
    end
  end
  if #missing == 0 then
    h.ok("public API complete")
  else
    h.error("missing API: " .. table.concat(missing, ", "))
  end
end

return M
