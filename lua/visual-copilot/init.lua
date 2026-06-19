local M = {}

local config = require("visual-copilot.config")

function M.setup(opts)
  config.setup(opts)
  require("visual-copilot.ui.highlight").setup_highlights()
  local cfg = config.get()
  if cfg.default_mappings then
    local m = cfg.mappings
    if m.ask then
      vim.keymap.set("x", m.ask, "<Plug>(visual-copilot-ask)", { desc = "Copilot: ask about selection" })
    end
    if m.edit then
      vim.keymap.set("x", m.edit, "<Plug>(visual-copilot-edit)", { desc = "Copilot: edit selection" })
    end
    if m.cancel then
      vim.keymap.set("n", m.cancel, "<Cmd>CopilotCancelInFlight<CR>", { desc = "Copilot: cancel in-flight" })
    end
  end
end

function M.ask()
  require("visual-copilot.ask").run()
end

function M.edit()
  require("visual-copilot.edit").run()
end

function M.cancel_all()
  require("visual-copilot.request").cancel_all()
end

return M
