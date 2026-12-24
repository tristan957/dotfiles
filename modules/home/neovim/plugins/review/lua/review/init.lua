local commit = require("review.commit")
local git = require("review.git")
local state = require("review.state")

local M = {}

---@param msg string
---@param level? integer
local function notify(msg, level)
  vim.notify("review: " .. msg, level or vim.log.levels.INFO)
end

--- Resolve a path, even one that no longer exists, through symlinks
---
---@param path string
---@return string
---@nodiscard
local function realpath(path)
  local real = vim.uv.fs_realpath(path)
  if real ~= nil then
    return real
  end

  local dir = vim.fs.dirname(path)
  if dir ~= path then
    return vim.fs.joinpath(realpath(dir), vim.fs.basename(path))
  end

  return path
end

--- Find the worktree a buffer belongs to
---
---@param buf integer
---@return string?
---@nodiscard
local function root_for(buf)
  if vim.fn.exists("*FugitiveWorkTree") == 1 then
    local worktree = vim.fn.FugitiveWorkTree(buf)
    if worktree ~= "" then
      return git.toplevel(worktree)
    end
  end

  return M.locate(buf) or git.toplevel(vim.fn.getcwd())
end

--- Find the worktree a file buffer belongs to and the file's path inside it
---
---@param buf integer
---@return string? root
---@return string? path Path relative to the worktree root
---@nodiscard
M.locate = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if vim.bo[buf].buftype ~= "" or name == "" or name:match("^%a[%w+.-]*://") then
    return nil, nil
  end

  local path = realpath(name)
  local dir = vim.fs.dirname(path)
  while vim.uv.fs_stat(dir) == nil do
    local parent = vim.fs.dirname(dir)
    if parent == dir then
      return nil, nil
    end
    dir = parent
  end

  local root = git.toplevel(dir)
  if root == nil then
    return nil, nil
  end

  return root, vim.fs.relpath(root, path)
end

--- Get the base of the active review for a buffer's worktree
---
---@param buf? integer Defaults to the current buffer
---@return string? base Full object name, or `nil` if there is no active review
---@nodiscard
M.base = function(buf)
  local root = root_for(buf or vim.api.nvim_get_current_buf())
  local review = root and state.get(root)
  if review == nil or not review.active then
    return nil
  end

  return review.base
end

--- Get the abbreviated review base for insertion on the command line
---
---@return string
---@nodiscard
M.insert_base = function()
  local root = root_for(vim.api.nvim_get_current_buf())
  local review = root and state.get(root)
  if root == nil or review == nil or not review.active then
    vim.schedule(function()
      notify("no active review", vim.log.levels.WARN)
    end)
    return ""
  end

  return git.short(root, review.base)
end

--- Check that the worktree can be switched without losing work
---
---@param root string
---@return boolean
local function ensure_clean(root)
  if git.is_dirty(root) then
    notify("the worktree has uncommitted changes", vim.log.levels.ERROR)
    return false
  end

  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.bo[buf].modified and M.locate(buf) == root then
      notify(
        "unsaved changes in " .. vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":~:."),
        vim.log.levels.ERROR
      )
      return false
    end
  end

  return true
end

--- Switch revisions with the old mini.diff index watchers detached.
---
---@param root string
---@param target review.Original|string
---@param review review.State
---@param active boolean
local function switch(root, target, review, active)
  local previous = state.get(root)
  local MiniDiff = _G.MiniDiff
  local buffers = {}
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    if vim.api.nvim_buf_is_loaded(buf) then
      local buf_root, path = M.locate(buf)
      if buf_root == root and path then
        local diff_enabled = MiniDiff and MiniDiff.get_buf_data(buf) ~= nil
        table.insert(buffers, { buf = buf, path = path, diff_enabled = diff_enabled })
        if diff_enabled then
          MiniDiff.disable(buf)
        end
      end
    end
  end

  local ok, err = git.switch(root, target)
  if ok then
    review.active = active
    state.set(root, review)
    vim.cmd.checktime()

    if git.submodules_differ(root) then
      notify("submodules are not updated and may not match this checkout", vim.log.levels.WARN)
    end
  end

  for _, item in ipairs(buffers) do
    local buf = item.buf
    if vim.api.nvim_buf_is_loaded(buf) then
      -- :checktime leaves old lines in place when checkout removes a file.
      local change = review.by_path[item.path]
      local prior = previous and previous.by_path[item.path]
      local deleted = (change and change.status == "D") or (prior and prior.status == "D")
      if ok and deleted and not vim.bo[buf].modified then
        vim.api.nvim_buf_call(buf, function()
          vim.cmd.edit()
        end)
      end
      if item.diff_enabled then
        MiniDiff.enable(buf)
      end
    end
  end

  return ok, err
end

--- Fill the quickfix list with the files a review changes
---
---@param root string
---@param review review.State
---@param changes review.Change[]
local function populate_quickfix(root, review, changes)
  local items = {}
  for _, change in ipairs(changes) do
    local text = change.status
    if change.old_path ~= nil then
      text = string.format("%s %s -> %s", change.status, change.old_path, change.path)
    end

    table.insert(items, {
      filename = vim.fs.joinpath(root, change.path),
      lnum = 1,
      text = text,
    })
  end

  vim.fn.setqflist({}, " ", {
    title = string.format(
      "Review %s..%s",
      git.short(root, review.base),
      git.short(root, review.head)
    ),
    items = items,
  })
  vim.cmd("botright copen")
  vim.cmd.wincmd("p")
end

--- Fire a `User` autocommand for other code to react to
---
---@param event "ReviewStart"|"ReviewEnd"
---@param root string
---@param review review.State
local function emit(event, root, review)
  vim.api.nvim_exec_autocmds("User", {
    pattern = event,
    modeline = false,
    data = { root = root, head = review.head, base = review.base },
  })
end

--- Check out a review and start comparing against its base
---
---@param root string
---@param head string
---@param base string
local function activate(root, head, base)
  if not ensure_clean(root) then
    return
  end

  local previous = state.get(root)
  local original = previous ~= nil and previous.active and previous.original or git.current(root)
  local changes = git.changes(root, base, head)

  local review = { head = head, base = base, original = original, active = true, by_path = {} }
  for _, change in ipairs(changes) do
    review.by_path[change.path] = change
  end
  local ok, err = switch(root, head, review, true)
  if not ok then
    notify(err or ("failed to check out " .. head), vim.log.levels.ERROR)
    return
  end

  populate_quickfix(root, review, changes)
  emit("ReviewStart", root, review)

  notify(string.format("reviewing %s against %s", git.short(root, head), git.short(root, base)))
end

--- Order commits from oldest to newest
---
---@param root string
---@param commits string[]
---@return string? oldest
---@return string? newest
---@nodiscard
local function bounds(root, commits)
  local oldest = commits[1]
  local newest = commits[1]
  for i = 2, #commits do
    if git.is_ancestor(root, commits[i], oldest) then
      oldest = commits[i]
    end
    if git.is_ancestor(root, newest, commits[i]) then
      newest = commits[i]
    end
  end

  for _, c in ipairs(commits) do
    if not git.is_ancestor(root, oldest, c) or not git.is_ancestor(root, c, newest) then
      return nil, nil
    end
  end

  return oldest, newest
end

--- Start reviewing the commit(s) under the cursor or in the range
---
---@param line1 integer
---@param line2 integer
---@param explicit boolean Whether a range was given
M.start = function(line1, line2, explicit)
  local buf = vim.api.nvim_get_current_buf()
  if vim.bo[buf].filetype ~= "git" then
    notify(":Review needs a git buffer, like the one :Git log opens", vim.log.levels.ERROR)
    return
  end

  local root = root_for(buf)
  if root == nil then
    notify("not inside a Git worktree", vim.log.levels.ERROR)
    return
  end

  local commits = {}
  local seen = {}
  for _, hash in ipairs(commit.from_buffer(buf, line1, line2, explicit)) do
    local full = git.commit(root, hash)
    if full ~= nil and not seen[full] then
      seen[full] = true
      table.insert(commits, full)
    end
  end

  if #commits == 0 then
    notify("no commit found", vim.log.levels.ERROR)
    return
  end

  local oldest, newest = bounds(root, commits)
  if oldest == nil or newest == nil then
    notify("the selected commits are not on a single line of history", vim.log.levels.ERROR)
    return
  end

  local base, err = git.parent(root, oldest)
  if err then
    notify(err, vim.log.levels.ERROR)
    return
  end
  if #commits > 1 and git.count(root, base, newest) ~= #commits then
    notify(
      "the selected commits are not contiguous; the review includes the commits between them",
      vim.log.levels.WARN
    )
  end

  activate(root, newest, base or git.empty_tree(root))
end

--- End the active review, or resume the last one
M.toggle = function()
  local root = root_for(vim.api.nvim_get_current_buf())
  local review = root and state.get(root)
  if root == nil or review == nil then
    notify("no review to resume")
    return
  end

  if not review.active then
    activate(root, review.head, review.base)
    return
  end

  if not ensure_clean(root) then
    return
  end

  local original_object = review.original.branch or git.short(root, review.original.commit)

  local ok, err = switch(root, review.original, review, false)
  if not ok then
    notify(err or ("failed to switch back to " .. original_object), vim.log.levels.ERROR)
    return
  end

  emit("ReviewEnd", root, review)

  notify("ended the review; back on " .. original_object)
end

--- Handle `:Review`
---
---@param args vim.api.keyset.create_user_command.command_args
M.command = function(args)
  if args.bang then
    M.toggle()
  else
    M.start(args.line1, args.line2, args.range > 0)
  end
end

return M
