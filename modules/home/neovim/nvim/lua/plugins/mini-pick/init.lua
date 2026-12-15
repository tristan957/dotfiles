---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.pick",
  lazy = false,
  cond = function()
    return vim.g.picker == "mini.pick"
  end,
  dependencies = {
    "nvim-mini/mini.extra",
    "nvim-mini/mini.icons",
  },
  config = function()
    local MiniPick = require("mini.pick")
    local MiniExtra = require("mini.extra")

    MiniPick.setup({
      mappings = {
        send_to_quickfix = {
          char = "<C-q>",
          func = function()
            local matches = MiniPick.get_picker_matches()
            if matches == nil then
              return
            end

            local items = #matches.marked > 0 and matches.marked or matches.all
            MiniPick.default_choose_marked(items, { list_type = "quickfix" })

            return true
          end,
        },
        send_to_loclist = {
          char = "<M-q>",
          func = function()
            local matches = MiniPick.get_picker_matches()
            if matches == nil then
              return
            end

            local items = #matches.marked > 0 and matches.marked or matches.all
            MiniPick.default_choose_marked(items, { list_type = "location" })

            return true
          end,
        },
      },
      window = {
        config = function()
          local height = math.floor(0.618 * vim.o.lines)
          local width = math.floor(0.618 * vim.o.columns)

          return {
            anchor = "NW",
            height = height,
            width = width,
            row = math.floor(0.5 * (vim.o.lines - height)),
            col = math.floor(0.5 * (vim.o.columns - width)),
          }
        end,
      },
    })

    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { desc = desc })
    end

    map("<leader>b", MiniPick.builtin.buffers, "Open buffer")
    map("<leader>c", function()
      MiniExtra.pickers.history({ scope = ":" })
    end, "View command history")
    map("<leader>w", MiniExtra.pickers.diagnostic, "View diagnostics")
    map("<leader>gc", MiniExtra.pickers.git_commits, "View commits")
    map("<leader>gC", function()
      MiniExtra.pickers.git_commits({ path = vim.api.nvim_buf_get_name(0) })
    end, "View current buffer commits")
    map("<leader>gb", MiniExtra.pickers.git_branches, "View git branches")
    map("<leader>gd", MiniExtra.pickers.git_hunks, "View git diff")
    map("<leader>h", MiniPick.builtin.help, "View help tags")
    map("<leader>j", function()
      MiniExtra.pickers.list({ scope = "jump" })
    end, "View jumplist")
    map("<leader>k", MiniExtra.pickers.keymaps, "View keymaps")
    map("<leader>/", MiniPick.builtin.grep_live, "Search for string")
    map("<leader>l", function()
      MiniExtra.pickers.list({ scope = "location" })
    end, "View location list")
    map("<leader>M", MiniExtra.pickers.manpages, "Open man pages")
    map("<leader>m", MiniExtra.pickers.marks, "View marks")
    map("<leader>q", function()
      MiniExtra.pickers.list({ scope = "quickfix" })
    end, "View quickfix list")
    map("<leader>r", MiniExtra.pickers.registers, "View registers")
    map("<leader>R", MiniPick.builtin.resume, "Resume last picker")
    map("<leader>sh", function()
      MiniExtra.pickers.history({ scope = "/" })
    end, "Open search history")
    map("<leader><leader>", MiniPick.builtin.files, "Find files")
  end,
}
