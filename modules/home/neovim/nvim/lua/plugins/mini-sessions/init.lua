---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.sessions",
  lazy = false,
  config = function()
    local fs = require("tristan957.utils.fs")
    local osc7577 = require("tristan957.osc7577")
    local MiniSessions = require("mini.sessions")

    MiniSessions.setup({
      verbose = {
        read = true,
        write = true,
        delete = true,
      },
      hooks = {
        pre = {
          delete = function(data)
            -- Clear the OSC7577 record only if the session is the current
            -- session
            if fs.realpath(vim.v.this_session) == data.path then
              osc7577.clear()
            end
          end,
        },
        post = {
          read = function(data)
            osc7577.report(data.path)
          end,
          write = function(data)
            osc7577.report(data.path)
          end,
        },
      },
    })

    local actions = { "read", "write", "delete" }
    local subcommands = { "read", "write", "delete", "select" }

    vim.api.nvim_create_user_command("Session", function(opts)
      local subcommand = opts.fargs[1]
      local arg = opts.fargs[2]

      if #opts.fargs > 2 then
        vim.notify("Too many arguments passed to Session", vim.log.levels.ERROR)
        return
      end

      local fn
      if subcommand == nil then
        fn = function()
          MiniSessions.select("read", { force = opts.bang })
        end
      elseif subcommand == "select" then
        if arg ~= nil and not vim.list_contains(actions, arg) then
          vim.notify("Unknown Session select action: " .. arg, vim.log.levels.ERROR)
          return
        end

        fn = function()
          MiniSessions.select(arg, { force = opts.bang })
        end
      elseif vim.list_contains(actions, subcommand) then
        fn = function()
          MiniSessions[subcommand](arg, { force = opts.bang })
        end
      else
        vim.notify("Unknown Session subcommand: " .. subcommand, vim.log.levels.ERROR)
        return
      end

      local ok, err = pcall(fn)
      if not ok then
        vim.notify(tostring(err), vim.log.levels.ERROR)
      end
    end, {
      nargs = "*",
      bang = true,
      desc = "Manage sessions (mini.sessions)",
      complete = function(arg_lead, cmd_line, _)
        local args = vim.split(cmd_line, "%s+", { trimempty = true })
        -- When the cursor follows whitespace, a new argument is being started
        local nargs = #args - (arg_lead == "" and 0 or 1)

        local candidates
        if nargs == 1 then
          candidates = subcommands
        elseif nargs == 2 then
          if args[2] == "select" then
            candidates = actions
          elseif vim.list_contains(actions, args[2]) then
            candidates = vim.tbl_keys(MiniSessions.detected)
            table.sort(candidates)
          end
        end

        return vim.tbl_filter(function(candidate)
          return vim.startswith(candidate, arg_lead)
        end, candidates or {})
      end,
    })
  end,
}
