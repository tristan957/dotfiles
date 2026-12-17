---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.starter",
  lazy = false,
  config = function()
    local git = require("tristan957.utils.git")
    local MiniStarter = require("mini.starter")

    local pickers = {
      ["mini.pick"] = {
        files = function()
          require("mini.pick").builtin.files()
        end,
        grep = function()
          require("mini.pick").builtin.grep_live()
        end,
        oldfiles = function()
          require("mini.extra").pickers.oldfiles()
        end,
      },
      ["fzf-lua"] = {
        files = function()
          require("fzf-lua").files()
        end,
        grep = function()
          require("fzf-lua").live_grep()
        end,
        oldfiles = function()
          require("fzf-lua").oldfiles()
        end,
      },
    }

    MiniStarter.setup({
      evaluate_single = true,
      header = [[
███╗   ██╗███████╗ ██████╗ ██╗   ██╗██╗███╗   ███╗
████╗  ██║██╔════╝██╔═══██╗██║   ██║██║████╗ ████║
██╔██╗ ██║█████╗  ██║   ██║██║   ██║██║██╔████╔██║
██║╚██╗██║██╔══╝  ██║   ██║╚██╗ ██╔╝██║██║╚██╔╝██║
██║ ╚████║███████╗╚██████╔╝ ╚████╔╝ ██║██║ ╚═╝ ██║
╚═╝  ╚═══╝╚══════╝ ╚═════╝   ╚═══╝  ╚═╝╚═╝     ╚═╝]],
      items = {
        function()
          local items = {
            {
              name = "Find files",
              action = function()
                pickers[vim.g.picker].files()
              end,
              section = "Actions",
            },
            {
              name = "New file",
              action = "enew | startinsert",
              section = "Actions",
            },
            {
              name = "Grep text",
              action = function()
                pickers[vim.g.picker].grep()
              end,
              section = "Actions",
            },
            {
              name = "Recent files",
              action = function()
                pickers[vim.g.picker].oldfiles()
              end,
              section = "Actions",
            },
          }

          if git.in_repo() then
            table.insert(items, {
              name = "Status",
              action = "Git ++curwin",
              section = "Actions",
            })
          end

          table.insert(items, { name = "Lazy", action = "Lazy", section = "Actions" })
          table.insert(items, { name = "Quit", action = "qa", section = "Actions" })

          return items
        end,
        MiniStarter.sections.sessions(5, true),
      },
      footer = "",
      content_hooks = {
        MiniStarter.gen_hook.aligning("center", "center"),
      },
      silent = true,
    })
  end,
}
