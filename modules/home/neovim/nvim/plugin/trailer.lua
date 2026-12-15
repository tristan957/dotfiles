---@param prefix string
local function insert(prefix)
  local cmd = vim
    .system({
      "git",
      "user",
    })
    :wait()

  if cmd.code ~= 0 then
    vim.notify('"git user" command failed', vim.log.levels.ERROR)
    return
  end

  local trailer = string.format("%s: %s", prefix, cmd.stdout)
  if vim.api.nvim_get_current_line() == "" then
    vim.api.nvim_put({ trailer }, "c", false, true)
  else
    vim.api.nvim_put({ trailer }, "l", true, true)
  end
end

--- Trailers offered by the picker and completion
---@type string[]
local known_prefixes = {
  "Reviewed-by",
  "Signed-off-by",
}

vim.api.nvim_create_autocmd("FileType", {
  group = vim.api.nvim_create_augroup("trailer", { clear = true }),
  pattern = {
    "gitcommit",
    "mail",
  },
  callback = function(ev)
    vim.api.nvim_buf_create_user_command(ev.buf, "Trailer", function(args)
      if #args.fargs == 0 then
        vim.ui.select(known_prefixes, {
          prompt = "Trailer to insert",
        }, function(prefix)
          if prefix == nil then
            return
          end

          insert(prefix)
        end)
      else
        local prefix = args.fargs[1]
        -- Git trailer tokens consist of alphanumeric characters and hyphens
        if not prefix:match("^[%w-]+$") then
          vim.notify("Invalid trailer: " .. prefix, vim.log.levels.ERROR)
          return
        end

        insert(prefix)
      end
    end, {
      nargs = "?",
      complete = function(arg_lead, _, _)
        return vim.tbl_filter(function(prefix)
          return vim.startswith(prefix:lower(), arg_lead:lower())
        end, known_prefixes)
      end,
    })
  end,
})
