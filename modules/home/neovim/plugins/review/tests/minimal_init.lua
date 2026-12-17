-- Test setup for both the test runner and child Neovim processes.
--
-- Dependencies come from the environment:
--   REVIEW_TEST_MINI      path to mini.nvim (provides mini.test and mini.diff)
--   REVIEW_TEST_FUGITIVE  path to vim-fugitive (optional; tests that need it are skipped)

local root = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h:h")

vim.opt.runtimepath:prepend(root)

for _, var in ipairs({ "REVIEW_TEST_MINI", "REVIEW_TEST_FUGITIVE" }) do
  local path = vim.env[var]
  if path ~= nil and path ~= "" then
    vim.opt.runtimepath:append(path)
  end
end

vim.o.swapfile = false
vim.o.shadafile = "NONE"

require("mini.test").setup()
