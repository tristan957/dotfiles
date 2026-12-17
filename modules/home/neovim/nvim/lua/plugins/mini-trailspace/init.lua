---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.trailspace",
  event = "BufReadPost",
  config = function()
    local MiniTrailspace = require("mini.trailspace")

    MiniTrailspace.setup({
      only_in_normal_buffers = true,
    })

    vim.api.nvim_create_autocmd("BufWritePre", {
      desc = "Remove trailing whitespace",
      callback = function(ev)
        if not vim.bo[ev.buf].modifiable or vim.b[ev.buf].minitrailspace_disable then
          return
        end

        -- If we ask for trailing whitespace, respect it
        if string.find(vim.bo[ev.buf].formatoptions, "w") ~= nil then
          return
        end

        MiniTrailspace.trim()
      end,
    })

    vim.api.nvim_create_autocmd("BufWritePre", {
      desc = "Remove extra trailing newlines",
      callback = function(ev)
        if not vim.bo[ev.buf].modifiable or vim.b[ev.buf].minitrailspace_disable then
          return
        end

        MiniTrailspace.trim_last_lines()
      end,
    })

    vim.api.nvim_create_autocmd({ "WinEnter", "BufEnter", "InsertLeave" }, {
      desc = "Stop highlighting trailing white space",
      callback = function(ev)
        if not vim.bo[ev.buf].modifiable then
          MiniTrailspace.unhighlight()
          return
        end

        if vim.b[ev.buf].minitrailspace_disable then
          MiniTrailspace.unhighlight()
          return
        end

        -- We should unhighlight in the case where we have allowed trailing
        -- whitespace
        local should_disable = string.find(vim.bo[ev.buf].formatoptions, "w") ~= nil
        vim.b[ev.buf].minitrailspace_disable = should_disable
        if should_disable then
          MiniTrailspace.unhighlight()
        end
      end,
    })
  end,
}
