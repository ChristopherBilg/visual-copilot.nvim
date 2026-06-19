local new_set = MiniTest.new_set
local eq = MiniTest.expect.equality
local context = require("visual-copilot.context")

local T = new_set()

T["capture reads the marked selection"] = function()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { "alpha", "beta", "gamma" })
  vim.api.nvim_set_current_buf(buf)
  vim.bo[buf].filetype = "text"
  -- select "beta" entirely: marks are {bufnum, lnum(1-idx), col(1-idx), off}
  vim.fn.setpos("'<", { buf, 2, 1, 0 })
  vim.fn.setpos("'>", { buf, 2, 4, 0 })
  local ctx = context.capture("Q")
  eq(ctx.selection, "beta")
  eq(ctx.filetype, "text")
  eq(ctx.prompt, "Q")
  eq(ctx.range.start_row, 1)
  eq(ctx.range.end_row, 1)
  eq(ctx.buffer, "alpha\nbeta\ngamma")
end

return T
