-- Open yazi in a floating Rex terminal
if vim.env.REX_BLOCK == nil or vim.fn.executable("rex") == 0 or vim.fn.executable("yazi") == 0 then
  return
end

-- Runs inside Rex: float a terminal in the same window as this Neovim
local FLOAT_SCRIPT = [[
local block = rex.session.describe_block({ block_id = rex.args.block }).block
local res = rex.session.new_layer({
  window_id = block.window_id,
  bounds = rex.args.bounds,
  focus = true,
  layout = {
    block = {
      flavor = "com.superlogical.terminal.shell",
      label = "yazi",
      options = { command = rex.args.command, cwd = rex.args.cwd },
    },
  },
})
return { block_id = res.block_ids[1] }
]]

--- Open yazi in a floating Rex terminal, editing any files that get chosen
---
---@param path string File to reveal, or directory to open
local function open_yazi(path)
  local cwd = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  local chooser_file = vim.fn.tempname()

  local function fail(msg)
    os.remove(chooser_file)
    vim.schedule(function()
      vim.notify("Failed to open yazi: " .. vim.trim(msg or ""), vim.log.levels.ERROR)
    end)
  end

  local args = vim.json.encode({
    block = vim.env.REX_BLOCK,
    cwd = cwd,
    bounds = { 0.05, 0.05, 0.9, 0.9 },
    command = { "yazi", "--chooser-file=" .. chooser_file, path },
  })

  vim.system(
    { "rex", "do", "--eval", FLOAT_SCRIPT, "--args", args, "--json" },
    { text = true },
    function(out)
      local ok, res = pcall(vim.json.decode, out.stdout or "")
      if out.code ~= 0 or not ok or type(res) ~= "table" then
        return fail(out.stderr)
      end

      -- Returns once yazi quits and the floating block goes away
      vim.system({ "rex", "wait", res.block_id }, { text = true }, function(waited)
        vim.schedule(function()
          local files = vim.uv.fs_stat(chooser_file) ~= nil and vim.fn.readfile(chooser_file) or {}
          os.remove(chooser_file)

          if waited.code ~= 0 then
            return vim.notify("yazi exited with code " .. waited.code, vim.log.levels.ERROR)
          end

          if #files == 0 then
            return
          end

          for i, file in ipairs(files) do
            if i == 1 then
              vim.cmd.edit(vim.fn.fnameescape(file))
            else
              vim.cmd.badd(vim.fn.fnameescape(file))
            end
          end

          vim.system({ "rex", "focus", vim.env.REX_BLOCK })
        end)
      end)
    end
  )
end

vim.keymap.set("n", "\\\\", function()
  local path = vim.api.nvim_buf_get_name(0)

  -- Fall back to the parent directory for files that don't exist yet, and to
  -- the working directory for buffers with no path (dashboard, terminals, etc.)
  if path == "" or vim.uv.fs_stat(path) == nil then
    local parent = path ~= "" and vim.fs.dirname(path) or nil
    path = parent ~= nil and vim.uv.fs_stat(parent) ~= nil and parent or vim.fn.getcwd()
  end

  open_yazi(path)
end, { desc = "Open parent directory in yazi" })

vim.keymap.set("n", "\\|", function()
  open_yazi(vim.fn.getcwd())
end, { desc = "Open current working directory in yazi" })
