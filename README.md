# visual-copilot.nvim

Ask the GitHub Copilot CLI about a visual selection, or have it edit the
selection in place. Requests are sandboxed, one-shot, and can run concurrently.

- **`:CopilotAsk`** (visual): type a question about the selection; the answer
  renders as markdown in a floating modal. One-shot, no chat.
- **`:CopilotEdit`** (visual): type an instruction; the modal closes, the region
  shows a loading highlight, and on success the selection is replaced with the
  returned code (single undo) plus a notify with line-change stats.
  Edits run in the background, so you can start another before the first
  finishes.
- **`:CopilotCancelInFlight`**: cancel all in-flight requests.

Copilot runs **sandboxed** (no file writes, no shell, no tools) as a pure text
transform: it receives your selection plus the buffer as context and returns
text. The plugin holds no credentials; the `copilot` CLI owns authentication.

## Requirements

- Neovim **0.11+**
- The GitHub Copilot CLI (`copilot`) on `PATH`, authenticated, with the
  "Copilot in the CLI" policy enabled. Verify with:
  `copilot -p "Reply with exactly one word: pong" -s --no-color`

## Install

With the built-in `vim.pack`:

```lua
vim.pack.add({ "https://github.com/ChristopherBilg/visual-copilot.nvim" })
```

`setup()` is optional. The plugin works out of the box.

## Mappings

Two `<Plug>` maps are always defined (visual mode); wire them as you like:

```lua
vim.keymap.set("x", "<Leader>aa", "<Plug>(visual-copilot-ask)",  { desc = "Copilot: ask about selection" })
vim.keymap.set("x", "<Leader>ae", "<Plug>(visual-copilot-edit)", { desc = "Copilot: edit selection" })
vim.keymap.set("n", "<Leader>ax", "<Cmd>CopilotCancelInFlight<CR>", { desc = "Copilot: cancel in-flight" })
```

Or opt into the suggested defaults: `require("visual-copilot").setup({ default_mappings = true })`.

## Configuration

Defaults shown; call `require("visual-copilot").setup({...})` to override:

```lua
require("visual-copilot").setup({
  cmd = "copilot",            -- executable or absolute path
  model = "auto",             -- --model; "auto" = Copilot picks
  effort = nil,               -- nil | low | medium | high | xhigh | max
  timeout_ms = 60000,         -- per-request hard timeout
  extra_args = {},            -- extra argv on every call (also the only, at-your-risk,
                              --   way to loosen the always-on sandbox)

  context = { include_buffer = true, max_bytes = 200000 },

  -- Request composition / extensibility
  prompt_file  = nil,         -- markdown file sent with EVERY request (re-read each time)
  instructions = nil,         -- string | fun(ctx)->string|string[]; global, additive
  ask  = { prompt_file = nil, instructions = nil, model = nil },
  edit = { prompt_file = nil, instructions = nil, model = nil },

  ui = {
    border = "rounded", width = 0.6, height = 0.5,
    spinner = { "⠋","⠙","⠹","⠸","⠼","⠴","⠦","⠧","⠇","⠏" }, spinner_interval_ms = 80,
  },
  edit_ui = {
    pending_marker = true, pending_marker_text = "⟳ Copilot…",
    success_flash = true, success_flash_ms = 300,
  },

  keymaps = {                 -- inside the modal (false to unbind any)
    send_insert = "<C-s>", send_normal = "<CR>",
    cancel = { "q", "<Esc>" }, close = { "q", "<Esc>" },
  },
  default_mappings = false,
  mappings = { ask = "<Leader>aa", edit = "<Leader>ae", cancel = "<Leader>ax" },

  max_in_flight = nil,        -- nil = unlimited concurrent requests
})
```

### Prompt files & instructions

`prompt_file` points to a markdown file sent with every request (re-read each
time, so you can edit it live). `instructions` is an additional string or
`function(ctx)`. Both support template vars: `{filetype}`, `{filepath}`,
`{filename}`, `{selection}`, `{buffer}`. Use the `ask`/`edit` sub-tables for
per-feature overrides (instructions, prompt_file, model).

## Health

`:checkhealth visual-copilot` checks the Neovim version, the `copilot` CLI,
your config, and plugin wiring.

## License

MIT
