local M = {}

local context = require("visual-copilot.context")
local prompt = require("visual-copilot.prompt")
local runner = require("visual-copilot.runner")
local request = require("visual-copilot.request")
local modal = require("visual-copilot.ui.modal")
local config = require("visual-copilot.config")

function M.run()
  local cfg = config.get()
  local ctx = context.capture()
  modal.open("Copilot Ask", function(text, m)
    ctx.prompt = text
    local composed, info = prompt.compose(ctx, cfg, "ask")
    if info.buffer_omitted then
      vim.notify("visual-copilot: buffer too large; sent selection only", vim.log.levels.WARN)
    end
    local handle, id
    handle = runner.spawn(cfg, runner.build_argv(cfg, composed, "ask"), function(res)
      if id then
        request.finish(id)
      end
      if not vim.api.nvim_win_is_valid(m.win) then
        return
      end
      if res.ok then
        modal.set_answer(m, vim.trim(res.output))
      else
        modal.set_error(m, res.error)
      end
    end)
    id = request.register(handle, { cleanup = m.close })
    modal.set_loading(m, "Asking Copilot…", function()
      pcall(function()
        handle:kill("sigterm")
      end)
      request.finish(id)
    end)
  end)
end

return M
