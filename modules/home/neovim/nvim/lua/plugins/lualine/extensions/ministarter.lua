local M = {}

local function BufferName()
  return "Dashboard"
end

M.sections = {
  lualine_a = { BufferName },
}

M.filetypes = { "ministarter" }

return M
