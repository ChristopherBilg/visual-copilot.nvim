local M = {}

local ns = vim.api.nvim_create_namespace("VisualCopilot")

local function set_highlights()
  vim.api.nvim_set_hl(0, "VisualCopilotPending", { link = "Visual", default = true })
  vim.api.nvim_set_hl(0, "VisualCopilotDone", { link = "DiffAdd", default = true })
  vim.api.nvim_set_hl(0, "VisualCopilotError", { link = "DiagnosticError", default = true })
end

-- Define default highlight links and keep them across :colorscheme switches.
function M.setup_highlights()
  set_highlights()
  local group = vim.api.nvim_create_augroup("VisualCopilotHighlights", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", { group = group, callback = set_highlights })
end

-- Mark a 0-indexed [start..end) range pending. Returns a region handle.
function M.mark_pending(bufnr, range, cfg)
  local hl_id = vim.api.nvim_buf_set_extmark(bufnr, ns, range.start_row, range.start_col, {
    end_row = range.end_row,
    end_col = range.end_col,
    hl_group = "VisualCopilotPending",
    right_gravity = false,
    end_right_gravity = true,
  })
  local marker_id
  if cfg.edit_ui.pending_marker then
    marker_id = vim.api.nvim_buf_set_extmark(bufnr, ns, range.start_row, 0, {
      virt_text = { { cfg.edit_ui.pending_marker_text, "VisualCopilotPending" } },
      virt_text_pos = "eol",
    })
  end
  return { bufnr = bufnr, hl_id = hl_id, marker_id = marker_id }
end

-- Current range of a pending region, or nil if the buffer/extmark is gone.
function M.resolve(region)
  if not vim.api.nvim_buf_is_valid(region.bufnr) then
    return nil
  end
  local pos = vim.api.nvim_buf_get_extmark_by_id(region.bufnr, ns, region.hl_id, { details = true })
  if not pos or pos[1] == nil then
    return nil
  end
  local details = pos[3] or {}
  if details.end_row == nil then
    return nil
  end
  return { start_row = pos[1], start_col = pos[2], end_row = details.end_row, end_col = details.end_col }
end

function M.clear(region)
  if not vim.api.nvim_buf_is_valid(region.bufnr) then
    return
  end
  vim.api.nvim_buf_del_extmark(region.bufnr, ns, region.hl_id)
  if region.marker_id then
    vim.api.nvim_buf_del_extmark(region.bufnr, ns, region.marker_id)
  end
end

-- Briefly flash a replaced range, then clear.
function M.flash_done(bufnr, range, cfg)
  if not cfg.edit_ui.success_flash or not vim.api.nvim_buf_is_valid(bufnr) then
    return
  end
  local id = vim.api.nvim_buf_set_extmark(bufnr, ns, range.start_row, range.start_col, {
    end_row = range.end_row,
    end_col = range.end_col,
    hl_group = "VisualCopilotDone",
  })
  vim.defer_fn(function()
    if vim.api.nvim_buf_is_valid(bufnr) then
      pcall(vim.api.nvim_buf_del_extmark, bufnr, ns, id)
    end
  end, cfg.edit_ui.success_flash_ms)
end

return M
