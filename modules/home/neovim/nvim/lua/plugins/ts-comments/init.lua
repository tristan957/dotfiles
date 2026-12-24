---@module "lazy"
---@module "ts-comments"

---@type LazySpec
return {
  "folke/ts-comments.nvim",
  event = "VeryLazy",
  ---@type TSCommentsOptions
  opts = {
    lang = {
      ini = "# %s",
    },
  },
}
