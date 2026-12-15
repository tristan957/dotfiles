vim.lsp.config("lua_ls", {
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, ".git") or vim.uv.cwd()
    local nvim = vim.fs.joinpath(root, "modules", "home", "neovim", "nvim")
    if vim.fs.relpath(nvim, vim.api.nvim_buf_get_name(bufnr)) then
      on_dir(nvim)
    else
      on_dir(root)
    end
  end,
  settings = {
    Lua = {
      diagnostics = {
        globals = { "rex" },
      },
    },
  },
})
