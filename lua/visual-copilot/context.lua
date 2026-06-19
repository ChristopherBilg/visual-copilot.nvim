local M = {}

-- Capture the current visual selection using the '<,'> marks (set when leaving
-- visual mode, e.g. via the :'<,'> command or a `:`-based <Plug> map). `prompt`
-- is the user's typed text (filled later by orchestration). Returns a ctx table.
function M.capture(prompt)
  local bufnr = vim.api.nvim_get_current_buf()
  local s = vim.fn.getpos("'<")
  local e = vim.fn.getpos("'>")
  local start_row, start_col = s[2] - 1, math.max(0, s[3] - 1)
  local end_row = e[2] - 1
  local last = vim.api.nvim_buf_get_lines(bufnr, end_row, end_row + 1, false)[1] or ""
  local end_col = math.min(e[3], #last) -- '> col is inclusive/1-idx; clamp to EOL
  local sel = vim.api.nvim_buf_get_text(bufnr, start_row, start_col, end_row, end_col, {})
  local name = vim.api.nvim_buf_get_name(bufnr)
  return {
    bufnr = bufnr,
    filetype = vim.bo[bufnr].filetype,
    filepath = name,
    filename = name ~= "" and vim.fn.fnamemodify(name, ":t") or "",
    selection = table.concat(sel, "\n"),
    buffer = table.concat(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false), "\n"),
    prompt = prompt,
    range = { start_row = start_row, start_col = start_col, end_row = end_row, end_col = end_col },
  }
end

return M
