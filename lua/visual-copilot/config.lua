local M = {}

M.defaults = {
  cmd = "copilot",
  model = "auto",
  effort = nil,
  timeout_ms = 60000,
  extra_args = {},
  context = { include_buffer = true, max_bytes = 200000 },
  prompt_file = nil,
  instructions = nil,
  ask = { prompt_file = nil, instructions = nil, model = nil },
  edit = { prompt_file = nil, instructions = nil, model = nil },
  ui = {
    border = "rounded",
    width = 0.6,
    height = 0.5,
    spinner = { "⠋", "⠙", "⠹", "⠸", "⠼", "⠴", "⠦", "⠧", "⠇", "⠏" },
    spinner_interval_ms = 80,
  },
  edit_ui = {
    pending_marker = true,
    pending_marker_text = "⟳ Copilot…",
    success_flash = true,
    success_flash_ms = 300,
  },
  keymaps = {
    send_insert = "<C-s>",
    send_normal = "<CR>",
    cancel = { "q", "<Esc>" },
    close = { "q", "<Esc>" },
  },
  default_mappings = false,
  mappings = { ask = "<Leader>aa", edit = "<Leader>ae", cancel = "<Leader>ax" },
  max_in_flight = nil,
}

local current = vim.deepcopy(M.defaults)

local VALID_EFFORT = { low = true, medium = true, high = true, xhigh = true, max = true, none = true }

-- Deep-merge opts over defaults, REPLACING list-valued options (deep_extend would
-- index-merge them, leaving stale default entries). Pure.
function M.normalize(opts)
  opts = opts or {}
  local cfg = vim.tbl_deep_extend("force", vim.deepcopy(M.defaults), opts)
  if opts.extra_args ~= nil then
    cfg.extra_args = opts.extra_args
  end
  if opts.ui and opts.ui.spinner ~= nil then
    cfg.ui.spinner = opts.ui.spinner
  end
  if opts.keymaps and opts.keymaps.cancel ~= nil then
    cfg.keymaps.cancel = opts.keymaps.cancel
  end
  if opts.keymaps and opts.keymaps.close ~= nil then
    cfg.keymaps.close = opts.keymaps.close
  end
  return cfg
end

-- Validate a normalized config. Returns (true) or (false, message). Pure.
function M.validate(cfg)
  if type(cfg.cmd) ~= "string" or cfg.cmd == "" then
    return false, "cmd must be a non-empty string"
  end
  if type(cfg.timeout_ms) ~= "number" or cfg.timeout_ms <= 0 then
    return false, "timeout_ms must be a positive number"
  end
  if cfg.effort ~= nil and not VALID_EFFORT[cfg.effort] then
    return false, "effort must be one of none|low|medium|high|xhigh|max"
  end
  if type(cfg.context.max_bytes) ~= "number" or cfg.context.max_bytes <= 0 then
    return false, "context.max_bytes must be a positive number"
  end
  return true
end

-- Apply user opts to the active config (raises on invalid input).
function M.setup(opts)
  local cfg = M.normalize(opts)
  local ok, err = M.validate(cfg)
  if not ok then
    error("visual-copilot: invalid config: " .. err)
  end
  current = cfg
  return current
end

function M.get()
  return current
end

return M
