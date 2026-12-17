---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.bracketed",
  event = "VeryLazy",
  opts = {
    -- Default Neovim keymap (b)
    buffer = { suffix = "", options = {} },
    comment = { suffix = "k", options = {} },
    conflict = { suffix = "x", options = {} },
    -- Default Neovim keymap (d)
    diagnostic = { suffix = "", options = {} },
    file = { suffix = "f", options = {} },
    indent = { suffix = "i", options = {} },
    jump = { suffix = "j", options = {} },
    -- Default Neovim keymap (l)
    location = { suffix = "", options = {} },
    oldfile = { suffix = "", options = {} },
    -- Default Neovim keymap (q)
    quickfix = { suffix = "", options = {} },
    treesitter = { suffix = "n", options = {} },
    undo = { suffix = "u", options = {} },
    window = { suffix = "w", options = {} },
    yank = { suffix = "y", options = {} },
  },
}
