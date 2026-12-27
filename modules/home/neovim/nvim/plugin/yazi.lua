-- Open yazi in a floating terminal, using Rex when available
if vim.fn.executable("yazi") == 0 then
  return
end

local in_rex = vim.env.REX_BLOCK ~= nil and vim.fn.executable("rex") == 1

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

--- Edit the files written by yazi's chooser, then remove the chooser file
---
---@param chooser_file string
---@param code integer Exit code of yazi
---@return boolean edited Whether any files were opened
local function edit_chosen(chooser_file, code)
  local files = vim.uv.fs_stat(chooser_file) ~= nil and vim.fn.readfile(chooser_file) or {}
  os.remove(chooser_file)

  if code ~= 0 then
    vim.notify("yazi exited with code " .. code, vim.log.levels.ERROR)
    return false
  end

  for i, file in ipairs(files) do
    if i == 1 then
      vim.cmd.edit(vim.fn.fnameescape(file))
    else
      vim.cmd.badd(vim.fn.fnameescape(file))
    end
  end

  return #files > 0
end

--- Run yazi in a floating Rex terminal
---
---@param command string[]
---@param cwd string
---@param chooser_file string
local function open_rex(command, cwd, chooser_file)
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
    command = command,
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
          if edit_chosen(chooser_file, waited.code) then
            vim.system({ "rex", "focus", vim.env.REX_BLOCK })
          end
        end)
      end)
    end
  )
end

--- Run yazi in a floating Neovim terminal
---
---@param command string[]
---@param cwd string
---@param chooser_file string
local function open_nvim(command, cwd, chooser_file)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"

  local function float_config()
    local width = math.floor(vim.o.columns * 0.9)
    local height = math.floor(vim.o.lines * 0.9)
    return {
      relative = "editor",
      width = width,
      height = height,
      col = math.floor((vim.o.columns - width) / 2),
      row = math.floor((vim.o.lines - height) / 2),
    }
  end

  local win = vim.api.nvim_open_win(
    buf,
    true,
    vim.tbl_extend("error", float_config(), { style = "minimal", title = " yazi " })
  )

  local resize = vim.api.nvim_create_autocmd("VimResized", {
    callback = function()
      if vim.api.nvim_win_is_valid(win) then
        vim.api.nvim_win_set_config(win, float_config())
      end
    end,
  })

  vim.fn.jobstart(command, {
    cwd = cwd,
    term = true,
    on_exit = function(_, code)
      vim.schedule(function()
        vim.api.nvim_del_autocmd(resize)

        -- Close the float first so that files open in the original window
        if vim.api.nvim_win_is_valid(win) then
          vim.api.nvim_win_close(win, true)
        end
        if vim.api.nvim_buf_is_valid(buf) then
          vim.api.nvim_buf_delete(buf, { force = true })
        end

        edit_chosen(chooser_file, code)
      end)
    end,
  })
  vim.cmd.startinsert()
end

--- Open yazi in a floating terminal, editing any files that get chosen
---
---@param path string File to reveal, or directory to open
local function open_yazi(path)
  local cwd = vim.fn.isdirectory(path) == 1 and path or vim.fs.dirname(path)
  local chooser_file = vim.fn.tempname()
  local command = { "yazi", "--chooser-file=" .. chooser_file, path }

  local open = in_rex and open_rex or open_nvim
  open(command, cwd, chooser_file)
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
