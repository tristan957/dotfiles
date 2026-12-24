---@module "dap"
---@module "lazy"

---@type LazySpec
return {
  "mfussenegger/nvim-dap",
  dependencies = {
    "mfussenegger/nluarepl",
  },
  lazy = true,
  cmd = { "DapNew", "DapToggleRepl" },
  keys = {
    { "<C-w>b", "<cmd>DapToggleRepl<cr>", desc = "Toggle the DAP REPL" },
    { "<Leader>dc", "<cmd>DapContinue<cr>", desc = "Continue the DAP session" },
    { "<Leader>db", "<cmd>DapToggleBreakpoint<cr>", desc = "Toggle a breakpoint" },
    { "<Leader>dd", "<cmd>DapDisconnect<cr>", desc = "Disconnect from the DAP session" },
    { "<Leader>dp", "<cmd>DapPause<cr>", desc = "Pause the DAP session" },
    { "<Leader>di", "<cmd>DapStepInto<cr>", desc = "Step into" },
    { "<Leader>do", "<cmd>DapStepOut<cr>", desc = "Step out" },
    { "<Leader>dn", "<cmd>DapStepOver<cr>", desc = "Step over" },
  },
  config = function()
    local dap = require("dap")

    dap.set_log_level("INFO")

    if vim.fn.has("macunix") == 1 then
      dap.configurations.c = require("plugins.dap.config.lldb")
      dap.configurations.rust = require("plugins.dap.config.rust-lldb")
    else
      dap.configurations.c = require("plugins.dap.config.gdb")
      dap.configurations.rust = require("plugins.dap.config.rust-gdb")
    end

    dap.adapters.gdb = require("plugins.dap.adapters.gdb")
    dap.adapters.lldb = require("plugins.dap.adapters.lldb")
    dap.adapters["rust-gdb"] = require("plugins.dap.adapters.rust-gdb")
    dap.adapters.python = require("plugins.dap.adapters.debugpy")

    dap.configurations.cpp = dap.configurations.c
  end,
}
