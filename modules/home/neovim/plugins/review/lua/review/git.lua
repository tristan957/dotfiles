local M = {}

---@param root string
---@param args string[]
---@return vim.SystemCompleted
local function run(root, args)
  local cmd = { "git", "-C", root }
  vim.list_extend(cmd, args)

  return vim.system(cmd, { text = true }):wait()
end

---@param root string
---@param args string[]
---@return string? stdout
---@return string? stderr
local function output(root, args)
  local result = run(root, args)
  if result.code ~= 0 then
    return nil, vim.trim(result.stderr or "")
  end

  return vim.trim(result.stdout or "")
end

--- Get the root of the worktree containing a directory
---
---@param dir string
---@return string?
---@nodiscard
M.toplevel = function(dir)
  local root = output(dir, { "rev-parse", "--show-toplevel" })
  if root == nil or root == "" then
    return nil
  end

  return vim.uv.fs_realpath(root) or root
end

--- Resolve a revision to a full commit hash
---
---@param root string
---@param rev string
---@return string?
---@nodiscard
M.commit = function(root, rev)
  return output(
    root,
    { "rev-parse", "--verify", "--quiet", "--end-of-options", rev .. "^{commit}" }
  )
end

--- Get the first parent of a commit
---
---@param root string
---@param commit string
---@return string? parent `nil` if the commit is a root commit
---@return string? err
---@nodiscard
M.parent = function(root, commit)
  local object, err = output(root, { "cat-file", "commit", commit })
  if not object then
    return nil, err
  end

  -- Revision traversal hides parents at a shallow boundary; the object does not.
  local parent = object:match("^tree %x+\nparent (%x+)\n")
  if parent and not M.commit(root, parent) then
    return nil, "parent " .. parent .. " is unavailable; fetch the missing history before reviewing"
  end

  return parent
end

--- Get the hash of the empty tree in the repository's object format
---
---@param root string
---@return string
---@nodiscard
M.empty_tree = function(root)
  return assert(output(root, { "hash-object", "-t", "tree", "/dev/null" }))
end

--- Abbreviate an object name
---
---@param root string
---@param rev string
---@return string
---@nodiscard
M.short = function(root, rev)
  return output(root, { "rev-parse", "--short", rev }) or rev
end

--- Check whether one commit is an ancestor of (or the same as) another
---
---@param root string
---@param ancestor string
---@param descendant string
---@return boolean
---@nodiscard
M.is_ancestor = function(root, ancestor, descendant)
  return run(root, { "merge-base", "--is-ancestor", ancestor, descendant }).code == 0
end

--- Count the commits reachable from `head` but not from `base`
---
---@param root string
---@param base string? `nil` to count all commits reachable from `head`
---@param head string
---@return integer
---@nodiscard
M.count = function(root, base, head)
  local args = { "rev-list", "--count", head }
  if base ~= nil then
    table.insert(args, "^" .. base)
  end

  return tonumber(output(root, args)) or 0
end

--- Check whether tracked files in the worktree have uncommitted changes
---
--- Submodule checkouts are ignored, because switching revisions leaves them as they are. Staged
--- submodule changes still count.
---
---@param root string
---@return boolean
---@nodiscard
M.is_dirty = function(root)
  return output(
    root,
    { "status", "--porcelain", "--untracked-files=no", "--ignore-submodules=all" }
  ) ~= "" or run(root, { "diff", "--cached", "--quiet", "--ignore-submodules=none" }).code ~= 0
end

--- Check whether any submodule checkout differs from what is committed. Only meaningful when the
--- worktree is not otherwise dirty.
---
---@param root string
---@return boolean
---@nodiscard
M.submodules_differ = function(root)
  return output(
    root,
    { "status", "--porcelain", "--untracked-files=no", "--ignore-submodules=untracked" }
  ) ~= ""
end

--- Get what is currently checked out
---
---@param root string
---@return review.Original
---@nodiscard
M.current = function(root)
  return {
    branch = output(root, { "symbolic-ref", "--quiet", "--short", "HEAD" }),
    commit = assert(M.commit(root, "HEAD")),
  }
end

--- Switch the worktree to a branch, or detach it at a commit
---
---@param root string
---@param target review.Original|string Branch to switch to, or commit to detach at
---@return boolean ok
---@return string? err
M.switch = function(root, target)
  local args = { "switch", "--quiet", "--no-overwrite-ignore" }
  if type(target) == "table" and target.branch ~= nil then
    table.insert(args, target.branch)
  else
    local commit = type(target) == "table" and target.commit or target
    vim.list_extend(args, { "--detach", commit })
  end

  local result = run(root, args)
  if result.code ~= 0 then
    return false, vim.trim(result.stderr or "")
  end

  return true
end

--- Get the contents of a file at a revision
---
---@param root string
---@param rev string
---@param path string Path relative to the worktree root
---@return string? contents `nil` if the file does not exist at the revision
---@nodiscard
M.show = function(root, rev, path)
  local result = run(root, { "show", rev .. ":" .. path })
  if result.code ~= 0 then
    return nil
  end

  return result.stdout
end

---@class review.Change
---@field status string Single letter status, like `M` or `A`
---@field path string Path relative to the worktree root
---@field old_path? string Previous path for renames and copies

--- Get the files that changed between two revisions
---
---@param root string
---@param base string
---@param head string
---@return review.Change[]
---@nodiscard
M.changes = function(root, base, head)
  local stdout = assert(output(root, { "diff", "--name-status", "-z", base, head }))
  local fields = vim.split(stdout, "\0", { plain = true, trimempty = true })

  local changes = {}
  local i = 1
  while i <= #fields do
    local status = fields[i]:sub(1, 1)
    if status == "R" or status == "C" then
      table.insert(changes, { status = status, old_path = fields[i + 1], path = fields[i + 2] })
      i = i + 3
    else
      table.insert(changes, { status = status, path = fields[i + 1] })
      i = i + 2
    end
  end

  return changes
end

return M
