local group = vim.api.nvim_create_augroup("autoformat", { clear = true })

vim.api.nvim_create_autocmd("BufWritePre", {
  desc = "Format on save",
  group = group,
  callback = function(ev)
    local formatting = require("tristan957.lsp.formatting")

    formatting.format(ev.buf)
  end,
})
