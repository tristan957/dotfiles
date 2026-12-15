vim.api.nvim_create_autocmd("BufWritePost", {
  group = vim.api.nvim_create_augroup("dynamic-filetype", { clear = true }),
  callback = function(ev)
    if vim.bo[ev.buf].filetype ~= "" then
      return
    end

    local ft = vim.filetype.match({ buf = ev.buf })
    if ft ~= nil then
      vim.bo[ev.buf].filetype = ft
    end
  end,
})
