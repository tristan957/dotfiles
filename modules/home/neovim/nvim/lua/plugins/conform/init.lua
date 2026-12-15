---@module "conform"
---@module "lazy"

--- Format with the named language server, always
---@param name string Name of the language server
---@return conform.FiletypeFormatterInternal
local function lsp(name)
  return { lsp_format = "prefer", name = name }
end

--- Format with the named language server, but only in projects that opt in by
--- having one of the root markers
---@param name string Name of the language server
---@param markers string[]
---@return fun(bufnr: integer): conform.FiletypeFormatterInternal
local function lsp_if_root(name, markers)
  return function(bufnr)
    if vim.fs.root(bufnr, markers) == nil then
      return {}
    end

    return lsp(name)
  end
end

local clangd = lsp_if_root("clangd", { ".clang-format" })
local biome = lsp_if_root("biome", { "biome.json", "biome.jsonc", ".biome.json", ".biome.jsonc" })

local pgindent = require("plugins.conform.pgindent")
local tf = require("tristan957.utils.terraform")

--- C sources are formatted with pgindent in Postgres checkouts, and by clangd
--- in projects that have a .clang-format
---@param bufnr integer
---@return conform.FiletypeFormatterInternal
local function c_formatters(bufnr)
  if pgindent.applies(bufnr) then
    return { "pgindent" }
  end

  return clangd(bufnr)
end

--- Determine which formatter to use for Terraform/OpenTofu files
---@param bufnr integer
---@return conform.FiletypeFormatterInternal
local function terraform_formatters(bufnr)
  local flavor = tf.flavor(vim.api.nvim_buf_get_name(bufnr))
  return lsp(flavor == "terraform" and "terraformls" or "tofu_ls")
end

---@type table<string, conform.FiletypeFormatter>
local formatters_by_ft = {
  c = c_formatters,
  cpp = c_formatters,
  go = lsp("gopls"),
  gomod = lsp("gopls"),
  gowork = lsp("gopls"),
  lua = lsp_if_root("stylua", { ".stylua.toml", "stylua.toml" }),
  nix = lsp_if_root("nib", { "nib.toml" }),
  rust = lsp_if_root("rust_analyzer", { ".rustfmt.toml", "rustfmt.toml" }),
  opentofu = terraform_formatters,
  terraform = terraform_formatters,
  ["terraform-vars"] = terraform_formatters,
  typst = lsp("tinymist"),
  zig = lsp("zls"),
}

for _, ft in ipairs({
  "astro",
  "css",
  "graphql",
  "html",
  "javascript",
  "javascriptreact",
  "json",
  "jsonc",
  "markdown",
  "svelte",
  "typescript",
  "typescriptreact",
  "vue",
  "yaml",
}) do
  formatters_by_ft[ft] = biome
end

---@type LazySpec
return {
  "stevearc/conform.nvim",
  event = "BufWritePre",
  cmd = "ConformInfo",
  ---@type conform.setupOpts
  opts = {
    formatters = {
      pgindent = pgindent.formatter,
    },
    formatters_by_ft = formatters_by_ft,
    format_on_save = {
      timeout_ms = 1000,
    },
    -- Most filetypes are intentionally not formatted, so stay quiet. Use
    -- :ConformInfo to see what applies to a buffer.
    notify_no_formatters = false,
  },
}
