---@module "lspconfig"

---@type vim.lsp.Config
return {
  before_init = function(_, config)
    local settings = config.settings --[[@as lspconfig.settings.tinymist]]

    settings.tinymist.rootPath = config.root_dir or vim.fn.getcwd()
  end,
  ---@type lspconfig.settings.tinymist
  settings = {
    tinymist = {
      formatterMode = "typstyle",
    },
  },
}
