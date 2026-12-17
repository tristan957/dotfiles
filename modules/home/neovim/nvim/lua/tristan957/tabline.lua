local M = {}

--- Whether any window in the tab shows a modified buffer
---@param tab integer
---@return boolean
---@nodiscard
local function is_modified(tab)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(tab)) do
    if vim.bo[vim.api.nvim_win_get_buf(win)].modified then
      return true
    end
  end

  return false
end

--- The icon for a buffer's filetype, if mini.icons is available
---@param buf integer
---@return string?
---@nodiscard
local function icon(buf)
  local filetype = vim.bo[buf].filetype
  if filetype == "" then
    return nil
  end

  local ok, MiniIcons = pcall(require, "mini.icons")
  if not ok then
    return nil
  end

  return (MiniIcons.get("filetype", filetype))
end

--- The text of a tab, based on the buffer in its current window
---@param tab integer
---@return string
---@nodiscard
local function label(tab)
  local buf = vim.api.nvim_win_get_buf(vim.api.nvim_tabpage_get_win(tab))

  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":t")
  if name == "" then
    name = "[No Name]"
  end

  local parts = { tostring(vim.api.nvim_tabpage_get_number(tab)) }

  local buf_icon = icon(buf)
  if buf_icon then
    table.insert(parts, buf_icon)
  end

  table.insert(parts, name)
  if is_modified(tab) then
    table.insert(parts, "[+]")
  end

  -- Escape so that names aren't interpreted as 'tabline' items
  return (table.concat(parts, " "):gsub("%%", "%%%%"))
end

--- Render the 'tabline'
---@return string
---@nodiscard
function M.render()
  local current = vim.api.nvim_get_current_tabpage()

  local parts = {}
  for _, tab in ipairs(vim.api.nvim_list_tabpages()) do
    table.insert(
      parts,
      string.format(
        "%%%dT%%#%s# %s ",
        vim.api.nvim_tabpage_get_number(tab),
        tab == current and "TabLineSel" or "TabLine",
        label(tab)
      )
    )
  end

  return table.concat(parts) .. "%T%#TabLineFill#"
end

return M
