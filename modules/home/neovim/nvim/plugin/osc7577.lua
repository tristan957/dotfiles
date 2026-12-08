local osc7577 = require("tristan957.osc7577")

-- If we have no token, we can't report anything
if not osc7577.token then
  return
end

vim.api.nvim_create_autocmd("VimEnter", {
  desc = "Report the session that was loaded at startup via OSC7577",
  group = vim.api.nvim_create_augroup("tristan957-osc7577", { clear = true }),
  once = true,
  callback = function()
    osc7577.report(vim.v.this_session)
  end,
})
