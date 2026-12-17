-- Open yazi in a sibling Rex pane
if vim.env.REX_BLOCK == nil or vim.fn.executable("rex") == 0 or vim.fn.executable("yazi") == 0 then
  return
end

--- Open yazi in a pane to the right of this one
---
---@param path string File to reveal, or directory to open
local function open_yazi(path)
  local cwd = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)

  vim.system({
    "rex",
    "split",
    "-b",
    vim.env.REX_BLOCK,
    "--split=right",
    "-c",
    cwd,
    -- Let yazi send opened files back to this Neovim
    "--env",
    "YAZI_NVIM_SERVER=" .. vim.v.servername,
    "--env",
    "YAZI_NVIM_BLOCK=" .. vim.env.REX_BLOCK,
    "--",
    "yazi",
    path,
  }, { text = true }, function(out)
    if out.code ~= 0 then
      vim.schedule(function()
        vim.notify("Failed to open yazi: " .. vim.trim(out.stderr or ""), vim.log.levels.ERROR)
      end)
    end
  end)
end

vim.keymap.set("n", "\\\\", function()
  local path = vim.api.nvim_buf_get_name(0)

  -- Fall back to the parent directory for files that don't exist yet, and to
  -- the working directory for buffers with no path (dashboard, terminals, etc.)
  if path == "" or vim.uv.fs_stat(path) == nil then
    local parent = path ~= "" and vim.fs.dirname(path) or nil
    path = parent ~= nil and vim.uv.fs_stat(parent) ~= nil and parent
      or vim.env.PWD
      or vim.uv.cwd()
      or "."
  end

  open_yazi(path)
end, { desc = "Open parent directory in yazi" })

vim.keymap.set("n", "\\|", function()
  open_yazi(vim.uv.cwd() or ".")
end, { desc = "Open current working directory in yazi" })
