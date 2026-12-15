---@module "lazy"

---@type LazySpec
return {
  "ibhagwan/fzf-lua",
  lazy = false,
  cond = function()
    return vim.g.picker == "fzf-lua"
  end,
  dependencies = {
    "nvim-mini/mini.icons",
  },
  config = function()
    local FzfLua = require("fzf-lua")

    FzfLua.setup({
      "telescope",
      defaults = {
        file_icons = "mini",
      },
      winopts = {
        height = 0.618,
        width = 0.618,
        row = 0.5,
        col = 0.5,
      },
      actions = {
        files = {
          true,
          ["ctrl-q"] = { fn = FzfLua.actions.file_sel_to_qf, prefix = "select-all" },
          ["alt-q"] = { fn = FzfLua.actions.file_sel_to_ll, prefix = "select-all" },
        },
      },
    })

    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { desc = desc })
    end

    map("<leader>b", FzfLua.buffers, "Open buffer")
    map("<leader>c", FzfLua.command_history, "View command history")
    map("<leader>w", FzfLua.diagnostics_workspace, "View diagnostics")
    map("<leader>gc", FzfLua.git_commits, "View commits")
    map("<leader>gC", FzfLua.git_bcommits, "View current buffer commits")
    map("<leader>gb", FzfLua.git_branches, "View git branches")
    map("<leader>gd", FzfLua.git_hunks, "View git diff")
    map("<leader>h", FzfLua.helptags, "View help tags")
    map("<leader>j", FzfLua.jumps, "View jumplist")
    map("<leader>k", FzfLua.keymaps, "View keymaps")
    map("<leader>/", FzfLua.live_grep, "Search for string")
    map("<leader>l", FzfLua.loclist, "View location list")
    map("<leader>M", FzfLua.manpages, "Open man pages")
    map("<leader>m", FzfLua.marks, "View marks")
    map("<leader>q", FzfLua.quickfix, "View quickfix list")
    map("<leader>r", FzfLua.registers, "View registers")
    map("<leader>R", FzfLua.resume, "Resume last picker")
    map("<leader>sh", FzfLua.search_history, "Open search history")
    map("<leader><leader>", FzfLua.files, "Find files")
  end,
}
