---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.visits",
  lazy = false,
  dependencies = {
    "nvim-mini/mini.extra",
  },
  config = function()
    local MiniVisits = require("mini.visits")
    local MiniExtra = require("mini.extra")

    MiniVisits.setup()

    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { desc = desc })
    end

    map("<leader>vv", MiniExtra.pickers.visit_paths, "View visited files")
    map("<leader>vl", MiniExtra.pickers.visit_labels, "View visit labels")
    map("<leader>vc", function()
      MiniExtra.pickers.visit_paths({ filter = "core" })
    end, "View core files")
    map("<leader>va", function()
      MiniVisits.add_label("core")
    end, "Add file to core")
    map("<leader>vd", function()
      MiniVisits.remove_label("core")
    end, "Remove file from core")
    map("<leader>vA", function()
      MiniVisits.add_label()
    end, "Add a label to file")
    map("<leader>vD", function()
      MiniVisits.remove_label()
    end, "Remove a label from file")
  end,
}
