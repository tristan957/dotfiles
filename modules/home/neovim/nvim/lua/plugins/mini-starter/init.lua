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

    -- Icons are added as separate content units instead of being part of the
    -- item names so that they don't get in the way of typing a query
    local icons = {
      ["Find files"] = " ",
      ["New file"] = " ",
      ["Grep text"] = " ",
      ["Recent files"] = " ",
      ["Status"] = " ",
      ["Lazy"] = " ",
      ["Quit"] = " ",
    }
    local section_icons = {
      Sessions = " ",
    }

    ---@param content table
    local function add_icons(content)
      local coords = MiniStarter.content_coords(content, "item")
      -- Go backwards to avoid conflicts when inserting units
      for i = #coords, 1, -1 do
        local line, unit = coords[i].line, coords[i].unit
        local item = content[line][unit].item
        local icon = icons[item.name] or section_icons[item.section] or " "

        table.insert(content[line], unit, {
          string = icon .. " ",
          type = "item_bullet",
          hl = "MiniStarterItemIcon",
          _item = item,
          _place_cursor = false,
        })
      end

      return content
    end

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
      footer = function()
        local ok, lazy = pcall(require, "lazy")
        local startuptime = ok and lazy.stats().startuptime or 0
        -- Lazy only records this once startup finishes, after the dashboard
        -- is first drawn (see the LazyVimStarted refresh below)
        if startuptime == 0 then
          return ""
        end
        return string.format("Started in %.2fms", startuptime)
      end,
      content_hooks = {
        MiniStarter.gen_hook.adding_bullet("░ "),
        add_icons,
        MiniStarter.gen_hook.aligning("center", "center"),
      },
      silent = true,
    })

    vim.api.nvim_create_autocmd("User", {
      pattern = "LazyVimStarted",
      desc = "Refresh the dashboard footer once the startup time is known",
      callback = function()
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
          if vim.api.nvim_buf_is_loaded(buf) and vim.bo[buf].filetype == "ministarter" then
            MiniStarter.refresh(buf)
          end
        end
      end,
    })
  end,
}
