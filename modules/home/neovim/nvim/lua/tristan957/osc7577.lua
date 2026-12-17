-- Programs report how to resume them with OSC 7577. Neovim doesn't currently do
-- that natively.
--
-- https://www.superlogical.com/rex/docs/build/program-resume

local M = {}

-- Don't let anything Neovim starts inherit the token
local token = vim.env.OSC7577_TOKEN
vim.env.OSC7577_TOKEN = nil

--- The token the terminal gave us, which is nil when it doesn't support
--- resuming programs
---@type string?
M.token = token

--- Whether a TUI is attached, as opposed to a headless server or a remote UI.
--- The terminal only goes away with the TUI, so this also tells a deliberate
--- exit from the terminal ending.
---@return boolean
---@nodiscard
local function has_tui()
  return vim.iter(vim.api.nvim_list_uis()):any(
    ---@param ui { stdout_tty: boolean }
    ---@return boolean
    function(ui)
      return ui.stdout_tty
    end
  )
end

--- The length every terminal has to accept, counting the sequence's start and end
local MAX_LENGTH = 2048

---@param fields string
---@return string
---@nodiscard
local function sequence(fields)
  -- The terminal runs the TUI, which is the parent of this server
  local body = ("pid=%d:time=%d:%s"):format(vim.uv.os_getppid(), os.time(), fields)
  local mac = vim.fn.sha256(body .. ":" .. token)
  return ("\27]7577;%s:mac=%s\27\\"):format(body, mac)
end

---@param fields string
---@return boolean
local function send(fields)
  local seq = sequence(fields)
  if #seq > MAX_LENGTH then
    return false
  end

  vim.api.nvim_ui_send(seq)
  return true
end

--- Tell the terminal to resume with `nvim -S <session>`
---@param session string The session file, which is made absolute since the
---   terminal resumes in a different working directory
function M.report(session)
  -- There is no token, so the terminal doesn't support OSC7577
  if not token then
    return
  end

  -- There is no session
  if session == "" then
    return
  end

  -- The terminal ending runs VimLeavePre too, which is when the record is
  -- needed
  if not has_tui() or vim.v.exiting ~= vim.NIL then
    return
  end

  session = vim.fs.normalize(vim.fs.abspath(session))

  local argv = vim.tbl_map(vim.base64.encode, { "nvim", "-S", session })
  local ok, sent = pcall(send, "argv=" .. table.concat(argv, ","))

  -- If we can't say how to resume, don't leave the earlier command in its place
  if not ok or not sent then
    M.clear()
  end
end

--- Tell the terminal to stop resuming this Neovim instance
function M.clear()
  -- If the terminal doesn't support OSC7577, there is nothing to clear. If no
  -- TUI is attached, the terminal may have ended, which is when the record has
  -- to stay.
  if not token or not has_tui() then
    return
  end

  pcall(send, "clear=1")
end

return M
