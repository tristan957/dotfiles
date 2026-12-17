---@module "lspconfig"

---@type vim.lsp.Config
return {
  filetypes = {
    "yaml",
    "yaml.openapi",
  },
  before_init = function(_, config)
    local schemastore = require("schemastore")
    local settings = config.settings --[[@as lspconfig.settings.yamlls]]

    settings.yaml.schemas = vim.tbl_extend("force", schemastore.yaml.schemas(), {
      ["https://devenv.sh/devenv.schema.json"] = {
        "devenv.yaml",
        "devenv.local.yaml",
      },
    })
  end,
  ---@type lspconfig.settings.yamlls
  settings = {
    yaml = {
      kubernetesCRDStore = {
        enable = true,
      },
      schemaStore = {
        enable = false,
        url = "",
      },
    },
  },
}
