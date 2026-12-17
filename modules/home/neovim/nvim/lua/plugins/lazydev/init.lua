---@module "lazy"
---@module "lazydev"

---@type LazySpec
return {
  "folke/lazydev.nvim",
  ft = "lua",
  ---@type lazydev.Config
  opts = {
    integrations = {
      lspconfig = false,
    },
    library = {
      { path = "fzf-lua", words = { "FzfLua" } },
      { path = "mini.ai", words = { "MiniAi" } },
      { path = "mini.align", words = { "MiniAlign" } },
      { path = "mini.bracketed", words = { "MiniBracketed" } },
      { path = "mini.diff", words = { "MiniDiff" } },
      { path = "mini.extra", words = { "MiniExtra" } },
      { path = "mini.icons", words = { "MiniIcons" } },
      { path = "mini.indentscope", words = { "MiniIndentscope" } },
      { path = "mini.input", words = { "MiniInput" } },
      { path = "mini.misc", words = { "MiniMisc" } },
      { path = "mini.move", words = { "MiniMove" } },
      { path = "mini.notify", words = { "MiniNotify" } },
      { path = "mini.pick", words = { "MiniPick" } },
      { path = "mini.sessions", words = { "MiniSessions" } },
      { path = "mini.splitjoin", words = { "MiniSplitjoin" } },
      { path = "mini.starter", words = { "MiniStarter" } },
      { path = "mini.surround", words = { "MiniSurround" } },
      { path = "mini.trailspace", words = { "MiniTrailspace" } },
    },
  },
}
