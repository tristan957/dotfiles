---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.statusline",
  lazy = false,
  dependencies = {
    "nvim-mini/mini.icons",
  },
  config = function()
    local MiniStatusline = require("mini.statusline")

    -- The builtin Git section seems to require mini.git which would collide
    -- with Fugitive
    local function section_git()
      if vim.fn.exists("*FugitiveHead") == 0 then
        return ""
      end

      local head = vim.fn.FugitiveHead(7)
      if head == "" then
        return ""
      end

      return " " .. head
    end

    MiniStatusline.setup({
      content = {
        active = function()
          local mode, mode_hl = MiniStatusline.section_mode({})

          return MiniStatusline.combine_groups({
            { hl = mode_hl, strings = { mode:upper() } },
            {
              hl = "MiniStatuslineDevinfo",
              strings = {
                section_git(),
                MiniStatusline.section_diff({}),
                MiniStatusline.section_diagnostics({}),
              },
            },
            "%<",
            { hl = "MiniStatuslineFilename", strings = { "%t%m%r" } },
            "%=",
            {
              hl = "MiniStatuslineDevinfo",
              strings = { MiniStatusline.section_fileinfo({ trunc_width = 120 }) },
            },
            {
              hl = mode_hl,
              strings = {
                MiniStatusline.section_searchcount({}),
                MiniStatusline.section_location({}),
              },
            },
          })
        end,
      },
    })
  end,
}
