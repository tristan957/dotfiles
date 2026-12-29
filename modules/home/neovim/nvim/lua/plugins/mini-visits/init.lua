---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.visits",
  lazy = false,
  opts = {},
  init = function()
    vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
      desc = "Don't track visits to Git's own files",
      pattern = "*/.git/*",
      callback = function(ctx)
        vim.b[ctx.buf].minivisits_disable = true
      end,
    })
  end,
}
