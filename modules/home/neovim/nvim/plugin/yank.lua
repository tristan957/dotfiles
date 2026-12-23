vim.api.nvim_create_autocmd("TextYankPost", {
  desc = "Highlight when yanking text",
  group = vim.api.nvim_create_augroup("yank", { clear = true }),
  callback = function()
    vim.hl.hl_op()
  end,
})

vim.keymap.set("n", "yY", "<Cmd>%yank<CR>", { desc = "Yank the whole file" })
