---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.notify",
  lazy = false,
  config = function()
    local MiniNotify = require("mini.notify")

    MiniNotify.setup()

    vim.api.nvim_create_user_command("Notifications", function()
      MiniNotify.show_history()
    end, { desc = "Show notification history" })
  end,
}
