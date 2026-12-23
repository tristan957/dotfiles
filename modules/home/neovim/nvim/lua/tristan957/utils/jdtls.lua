local M = {}

--- jdtls needs  a separate data directory for each project
---
--- Use this function to get a data directory.
---@return string
---@nodiscard
M.data_dir = function(root)
  return vim.fs.joinpath(vim.fn.stdpath("cache") --[[@as string]], "jdtls", vim.fn.sha256(root))
end

return M
