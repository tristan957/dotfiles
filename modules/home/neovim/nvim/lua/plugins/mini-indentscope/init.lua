---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.indentscope",
  event = { "BufNewFile", "BufReadPre" },
  opts = function()
    return {
      draw = {
        animation = require("mini.indentscope").gen_animation.none(),
        delay = 0,
      },
      mappings = {
        object_scope = "i|",
        object_scope_with_border = "a|",
        goto_top = "[|",
        goto_bottom = "]|",
      },
      symbol = "▎",
    }
  end,
  init = function()
    vim.api.nvim_create_autocmd("FileType", {
      desc = "Disable mini.indentscope where indentation isn't meaningful",
      pattern = {
        "help",
        "ministarter",
      },
      callback = function(ev)
        vim.b[ev.buf].miniindentscope_disable = true
      end,
    })
  end,
}
