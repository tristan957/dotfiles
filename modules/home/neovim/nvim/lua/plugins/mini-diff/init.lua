---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.diff",
  lazy = false,
  opts = function()
    local diff = require("mini.diff")

    return {
      source = {
        require("review.minidiff").source(),
        diff.gen_source.git(),
      },
      view = {
        style = "sign",
        signs = {
          add = "┃",
          change = "┃",
          delete = "┃",
        },
      },
    }
  end,
}
