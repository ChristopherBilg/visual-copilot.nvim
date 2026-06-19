-- Minimal init for headless mini.test runs. Clones mini.nvim into .test-deps
-- on first run, then puts both it and this plugin on the runtimepath.
local root = vim.fn.fnamemodify(".", ":p")
local deps = root .. ".test-deps/mini.nvim"
if vim.fn.isdirectory(deps) == 0 then
  vim.fn.system({ "git", "clone", "--depth=1", "https://github.com/echasnovski/mini.nvim", deps })
end
vim.opt.runtimepath:append(deps)
vim.opt.runtimepath:append(root)
require("mini.test").setup({
  collect = {
    find_files = function()
      return vim.fn.globpath("tests", "**/test_*.lua", true, true)
    end,
  },
})
