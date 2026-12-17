vim.lsp.config("lua_ls", {
  root_dir = function(bufnr, on_dir)
    local root = vim.fs.root(bufnr, ".git") or vim.fn.getcwd()
    local nvim = vim.fs.joinpath(root, "modules", "home", "neovim", "nvim")
    -- Projects inside the repository, like Neovim plugins, have their own .luarc.json
    local project = vim.fs.root(bufnr, ".luarc.json")
    if project ~= nil and vim.fs.relpath(root, project) then
      on_dir(project)
    elseif vim.fs.relpath(nvim, vim.api.nvim_buf_get_name(bufnr)) then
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
