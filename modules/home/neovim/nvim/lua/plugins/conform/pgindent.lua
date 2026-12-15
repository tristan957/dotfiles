---@module "conform"

local M = {}

local PGINDENT = "src/tools/pgindent/pgindent"

--- Find the root of the Postgres checkout that the buffer belongs to. HISTORY
--- only exists at the top level, and covers source tarballs that have no .git.
---@param bufnr integer
---@return string?
local function root(bufnr)
  -- vim.fs.root() would fall back to the working directory for these
  if vim.api.nvim_buf_get_name(bufnr) == "" then
    return nil
  end

  local checkout = vim.fs.root(bufnr, { ".git", "HISTORY" })
  if checkout == nil or vim.uv.fs_stat(vim.fs.joinpath(checkout, PGINDENT)) == nil then
    return nil
  end

  return checkout
end

--- Find pg_bsd_indent, which pgindent needs: first on PATH, then in a build
--- directory of the Postgres checkout
---@param checkout string Root of the Postgres checkout
---@return string?
local function pg_bsd_indent(checkout)
  if vim.fn.executable("pg_bsd_indent") == 1 then
    return "pg_bsd_indent"
  end

  local pattern =
    vim.fs.joinpath(checkout, "build*", "src", "tools", "pg_bsd_indent", "pg_bsd_indent")
  for _, path in ipairs(vim.fn.glob(pattern, false, true)) do
    if vim.fn.executable(path) == 1 then
      return path
    end
  end

  return nil
end

--- Whether pgindent would skip the file. The temporary file that conform hands
--- to pgindent has a different name, so pgindent can't make this call itself.
---@param checkout string Root of the Postgres checkout
---@param filename string
---@return boolean
local function skips(checkout, filename)
  -- Files generated from Bison and flex sources
  local stem = filename:match("^(.*)%.[ch]$")
  if stem ~= nil and (vim.uv.fs_stat(stem .. ".y") or vim.uv.fs_stat(stem .. ".l")) then
    return true
  end

  local exclude = vim.fs.joinpath(checkout, "src", "tools", "pgindent", "exclude_file_patterns")
  local ok, lines = pcall(vim.fn.readfile, exclude)
  if not ok then
    return false
  end

  for _, line in ipairs(lines) do
    if line ~= "" and not vim.startswith(line, "#") then
      local compiled, regex = pcall(vim.regex, "\\C\\v" .. line)
      if compiled and regex:match_str(filename) then
        return true
      end
    end
  end

  return false
end

--- Whether the buffer is a C source file or header in a Postgres checkout
---@param bufnr integer
---@return boolean
function M.applies(bufnr)
  return vim.api.nvim_buf_get_name(bufnr):match("%.[ch]$") ~= nil and root(bufnr) ~= nil
end

-- pgindent only works on files, so conform formats a temporary copy of the
-- buffer next to the original
---@type conform.FormatterConfigOverride
M.formatter = {
  command = function(_, ctx)
    return vim.fs.joinpath(root(ctx.buf) --[[@as string]], PGINDENT)
  end,
  args = function(_, ctx)
    return {
      "--indent=" .. pg_bsd_indent(root(ctx.buf) --[[@as string]]),
      "$FILENAME",
    }
  end,
  stdin = false,
  -- Running from the root lets pgindent find typedefs.list by itself
  cwd = function(_, ctx)
    return root(ctx.buf)
  end,
  require_cwd = true,
  condition = function(_, ctx)
    local checkout = root(ctx.buf)
    -- ctx.filename is the temporary file, so use the name of the buffer
    if checkout == nil or skips(checkout, vim.api.nvim_buf_get_name(ctx.buf)) then
      return false
    end

    if pg_bsd_indent(checkout) == nil then
      vim.notify_once(
        "pgindent: pg_bsd_indent is neither on PATH nor in a build directory of " .. checkout,
        vim.log.levels.WARN
      )
      return false
    end

    return true
  end,
}

return M
