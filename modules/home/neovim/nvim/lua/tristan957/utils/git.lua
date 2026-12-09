local M = {}

--- Check whether or not Neovim is running as the GIT_EDITOR
---
---@return boolean
---@nodiscard
M.is_editor = function()
  return vim.env.GIT_EXEC_PATH ~= nil
end

--- Check whether or not the current working directory is inside a Git repository
---
---@return boolean
---@nodiscard
M.in_repo = function()
  return vim.fs.root(vim.uv.cwd() or "", ".git") ~= nil
end

return M
