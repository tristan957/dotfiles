---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.starter",
  lazy = false,
  config = function()
    local git = require("tristan957.utils.git")
    local MiniStarter = require("mini.starter")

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
                require("mini.pick").builtin.files()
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
                require("mini.pick").builtin.grep_live()
              end,
              section = "Actions",
            },
            {
              name = "Recent files",
              action = function()
                require("mini.extra").pickers.oldfiles()
              end,
              section = "Actions",
            },
          }

          if git.in_repo() then
            table.insert(items, {
              name = "Status",
              action = "Git",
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
