local M = {}

local context = require("visual-copilot.context")
local prompt = require("visual-copilot.prompt")
local runner = require("visual-copilot.runner")
local request = require("visual-copilot.request")
local highlight = require("visual-copilot.ui.highlight")
local modal = require("visual-copilot.ui.modal")
local config = require("visual-copilot.config")

function M.run()
  local cfg = config.get()
  if not request.can_start(cfg) then
    vim.notify("visual-copilot: max in-flight requests reached", vim.log.levels.WARN)
    return
  end
  local ctx = context.capture()
  modal.open("Copilot Edit", function(text, m)
    ctx.prompt = text
    local composed, info = prompt.compose(ctx, cfg, "edit")
    m.close() -- close immediately; the request runs in the background
    if info.buffer_omitted then
      vim.notify("visual-copilot: buffer too large; sent selection only", vim.log.levels.WARN)
    end

    local region = highlight.mark_pending(ctx.bufnr, ctx.range, cfg)
    local handle, id
    handle = runner.spawn(cfg, runner.build_argv(cfg, composed, "edit"), function(res)
      if id then
        request.finish(id)
      end
      if not res.ok then
        highlight.clear(region)
        vim.notify("visual-copilot edit failed: " .. res.error, vim.log.levels.ERROR)
        return
      end
      local new_code = prompt.strip_fences(res.output)
      if new_code == "" then
        highlight.clear(region)
        vim.notify("visual-copilot: Copilot returned no replacement code; edit aborted", vim.log.levels.WARN)
        return
      end
      -- Resolve the region's current bounds from its extmark BEFORE clearing it
      -- (clearing deletes the extmark, which would make resolve() return nil).
      local cur = highlight.resolve(region)
      highlight.clear(region)
      if not cur then
        vim.notify("visual-copilot: target region no longer valid; edit aborted", vim.log.levels.ERROR)
        return
      end
      local lines = vim.split(new_code, "\n", { plain = true })
      vim.api.nvim_buf_set_text(ctx.bufnr, cur.start_row, cur.start_col, cur.end_row, cur.end_col, lines)
      local last_len = #lines[#lines]
      local applied = {
        start_row = cur.start_row,
        start_col = cur.start_col,
        end_row = cur.start_row + #lines - 1,
        end_col = #lines == 1 and (cur.start_col + last_len) or last_len,
      }
      highlight.flash_done(ctx.bufnr, applied, cfg)
      vim.notify(
        "visual-copilot: " .. prompt.format_stats(prompt.diff_stats(ctx.selection, new_code)),
        vim.log.levels.INFO
      )
    end)
    id = request.register(handle, {
      cleanup = function()
        highlight.clear(region)
      end,
    })
  end)
end

return M
