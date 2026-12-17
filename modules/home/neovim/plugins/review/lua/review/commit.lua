local M = {}

--- Characters `git log --graph` draws before a commit
local GRAPH = "^[%s%*|/\\_.%-]*"

---@param text string
---@param prefix string
---@return string?
local function word(text, prefix)
  return text:match("^" .. prefix .. "(%x+)%s") or text:match("^" .. prefix .. "(%x+)$")
end

--- Extract the hash of a `commit <hash>` header
---
---@param line string
---@return string?
local function header(line)
  return word((line:gsub(GRAPH, "")), "commit ")
end

--- Extract a commit hash from a line of `git log` output
---
--- Handles `--oneline` lines, `--graph` lines, and the `commit <hash>` header of the full format.
---
---@param line string
---@return string?
---@nodiscard
M.hash = function(line)
  local text = line:gsub(GRAPH, "")
  local hash = word(text, "commit ") or word(text, "")
  if hash ~= nil and #hash >= 7 then
    return hash
  end

  return nil
end

--- Get the commit hashes a `:Review` invocation refers to
---
--- In a Fugitive commit buffer, this is the buffer's commit. Otherwise, it is the hash on each line
--- of the range. Without an explicit range, the nearest `commit <hash>` header above the cursor is
--- used when the cursor line has no hash, so that the full log format works from anywhere inside an
--- entry.
---
---@param buf integer
---@param line1 integer
---@param line2 integer
---@param explicit boolean Whether a range was given
---@return string[]
---@nodiscard
M.from_buffer = function(buf, line1, line2, explicit)
  if vim.b[buf].fugitive_type == "commit" and vim.fn.exists("*FugitiveParse") == 1 then
    local commit = vim.api.nvim_buf_call(buf, function()
      return vim.fn.FugitiveParse()[1]
    end)
    if commit ~= nil and commit ~= "" then
      return { commit }
    end
  end

  local hashes = {}
  for _, line in ipairs(vim.api.nvim_buf_get_lines(buf, line1 - 1, line2, false)) do
    local hash = M.hash(line)
    if hash ~= nil then
      table.insert(hashes, hash)
    end
  end

  if #hashes == 0 and not explicit then
    for _, line in ipairs(vim.fn.reverse(vim.api.nvim_buf_get_lines(buf, 0, line1 - 1, false))) do
      local hash = header(line)
      if hash ~= nil then
        table.insert(hashes, hash)
        break
      end
    end
  end

  return hashes
end

return M
