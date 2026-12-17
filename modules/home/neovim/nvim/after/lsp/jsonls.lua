---@module "lspconfig"

---@type vim.lsp.Config
return {
  filetypes = {
    "json",
    "json.openapi",
    "jsonc",
  },
  before_init = function(_, config)
    local schemastore = require("schemastore")
    local settings = config.settings --[[@as lspconfig.settings.jsonls]]

    settings.json.schemas = schemastore.json.schemas({
      extra = {
        {
          name = "LuaLS Settings",
          description = "lua-language-server settings",
          url = "https://raw.githubusercontent.com/LuaLS/vscode-lua/master/setting/schema.json",
          fileMatch = { ".luarc.json", ".luarc.jsonc" },
        },
      },
    })
  end,
  ---@type lspconfig.settings.jsonls
  settings = {
    json = {
      validate = {
        enable = true,
      },
    },
  },
}
