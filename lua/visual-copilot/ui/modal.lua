local M = {}
local config = require("visual-copilot.config")

local function geometry(cfg)
  local function dim(v, total)
    if v < 1 then
      return math.max(1, math.floor(total * v))
    end
    return math.min(total, math.floor(v))
  end
  local w, h = dim(cfg.ui.width, vim.o.columns), dim(cfg.ui.height, vim.o.lines)
  return w, h, math.floor((vim.o.lines - h) / 2), math.floor((vim.o.columns - w) / 2)
end

local function stop_timer(self)
  if self.timer then
    self.timer:stop()
    if not self.timer:is_closing() then
      self.timer:close()
    end
    self.timer = nil
  end
end

local function as_list(v)
  if v == false or v == nil then
    return {}
  end
  return type(v) == "table" and v or { v }
end

local function map(buf, mode, lhs, fn)
  for _, l in ipairs(as_list(lhs)) do
    vim.keymap.set(mode, l, fn, { buffer = buf, nowait = true, silent = true })
  end
end

-- Open a prompt modal. on_submit(text, self) runs on send; on_cancel() on quit.
function M.open(title, on_submit, on_cancel)
  local cfg = config.get()
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  local w, h, row, col = geometry(cfg)
  local win = vim.api.nvim_open_win(buf, true, {
    relative = "editor",
    width = w,
    height = h,
    row = row,
    col = col,
    style = "minimal",
    border = cfg.ui.border,
    title = " " .. title .. " ",
    title_pos = "center",
    footer = " <C-s>/<CR> send · q/<Esc> cancel ",
    footer_pos = "center",
  })

  local self = { buf = buf, win = win, cfg = cfg, timer = nil, submitted = false }

  function self.close()
    stop_timer(self)
    if vim.api.nvim_win_is_valid(win) then
      pcall(vim.api.nvim_win_close, win, true)
    end
  end

  local function submit()
    if self.submitted or not vim.api.nvim_buf_is_valid(buf) then
      return
    end
    local text = vim.trim(table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n"))
    if text == "" then
      return
    end
    self.submitted = true
    on_submit(text, self)
  end

  local function cancel()
    self.close()
    if on_cancel then
      on_cancel()
    end
  end

  map(buf, { "n", "i" }, cfg.keymaps.send_insert, function()
    vim.cmd("stopinsert")
    submit()
  end)
  map(buf, "n", cfg.keymaps.send_normal, submit)
  map(buf, "n", cfg.keymaps.cancel, cancel)

  vim.cmd("startinsert")
  return self
end

-- Switch the modal to an animated loading state. on_cancel_loading (optional) is
-- bound to the cancel keys so quitting mid-flight can kill the job.
function M.set_loading(self, message, on_cancel_loading)
  vim.bo[self.buf].modifiable = true
  local frames = self.cfg.ui.spinner
  local i = 0
  local function render()
    if not vim.api.nvim_buf_is_valid(self.buf) then
      return
    end
    i = (i % #frames) + 1
    vim.api.nvim_buf_set_lines(
      self.buf,
      0,
      -1,
      false,
      { "  " .. frames[i] .. "  " .. (message or "Asking Copilot…") }
    )
  end
  render()
  self.timer = assert(vim.uv.new_timer())
  self.timer:start(self.cfg.ui.spinner_interval_ms, self.cfg.ui.spinner_interval_ms, vim.schedule_wrap(render))
  if on_cancel_loading then
    map(self.buf, "n", self.cfg.keymaps.cancel, function()
      self.close()
      on_cancel_loading()
    end)
  end
end

local function finalize_readonly(self, lines, footer)
  stop_timer(self)
  if not vim.api.nvim_buf_is_valid(self.buf) then
    return
  end
  vim.bo[self.buf].modifiable = true
  vim.api.nvim_buf_set_lines(self.buf, 0, -1, false, lines)
  vim.bo[self.buf].modifiable = false
  map(self.buf, "n", self.cfg.keymaps.close, self.close)
  if vim.api.nvim_win_is_valid(self.win) then
    vim.api.nvim_win_set_config(self.win, { footer = footer, footer_pos = "center" })
  end
  vim.cmd("stopinsert")
end

-- Render the markdown answer (read-only, tree-sitter highlighted, close keys).
function M.set_answer(self, text)
  finalize_readonly(self, vim.split(text, "\n", { plain = true }), " q/<Esc> close ")
  vim.bo[self.buf].filetype = "markdown"
  pcall(vim.treesitter.start, self.buf, "markdown")
end

-- Render an error inside the modal.
function M.set_error(self, message)
  finalize_readonly(self, vim.split("Error: " .. message, "\n", { plain = true }), " q/<Esc> close ")
  if vim.api.nvim_win_is_valid(self.win) then
    vim.api.nvim_set_option_value("winhl", "NormalFloat:VisualCopilotError", { win = self.win })
  end
end

return M
