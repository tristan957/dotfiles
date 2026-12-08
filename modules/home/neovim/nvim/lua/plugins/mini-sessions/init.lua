---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.sessions",
  lazy = false,
  config = function()
    local fs = require("tristan957.utils.fs")
    local osc7577 = require("tristan957.osc7577")

    require("mini.sessions").setup({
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
  end,
}
