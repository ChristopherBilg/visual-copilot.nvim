if vim.g.loaded_visual_copilot then
  return
end
vim.g.loaded_visual_copilot = true

require("visual-copilot.ui.highlight").setup_highlights()

vim.api.nvim_create_user_command("CopilotAsk", function()
  require("visual-copilot.ask").run()
end, { range = true, desc = "Ask Copilot about the visual selection" })

-- `:`-based map so '<,'> marks are set before the command runs.
vim.keymap.set("x", "<Plug>(visual-copilot-ask)", ":CopilotAsk<CR>", { silent = true })

vim.api.nvim_create_user_command("CopilotEdit", function()
  require("visual-copilot.edit").run()
end, { range = true, desc = "Have Copilot edit the visual selection" })

vim.api.nvim_create_user_command("CopilotCancelInFlight", function()
  require("visual-copilot.request").cancel_all()
end, { desc = "Cancel all in-flight Copilot requests" })

vim.keymap.set("x", "<Plug>(visual-copilot-edit)", ":CopilotEdit<CR>", { silent = true })
