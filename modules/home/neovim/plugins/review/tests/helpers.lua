local M = {}

M.init = vim.fn.fnamemodify(debug.getinfo(1, "S").source:sub(2), ":p:h") .. "/minimal_init.lua"

--- Run git in a directory and return its trimmed output
---
---@param dir string
---@param ... string
---@return string
M.git = function(dir, ...)
  local result = vim.system({ "git", "-C", dir, ... }, { text = true }):wait()
  if result.code ~= 0 then
    error(string.format("git %s failed: %s", table.concat({ ... }, " "), result.stderr))
  end

  return vim.trim(result.stdout)
end

--- Create an empty repository on branch `main`
---
---@return string
M.repo = function()
  local dir = vim.fn.tempname()
  vim.fn.mkdir(dir, "p")
  dir = assert(vim.uv.fs_realpath(dir))

  M.git(dir, "init", "--quiet", "--initial-branch=main")
  M.git(dir, "config", "user.name", "Review Test")
  M.git(dir, "config", "user.email", "review@example.com")
  M.git(dir, "config", "commit.gpgSign", "false")

  return dir
end

--- Write files into a worktree. A `false` value deletes the file.
---
---@param dir string
---@param files table<string, string|false>
M.write = function(dir, files)
  for path, contents in pairs(files) do
    local full = vim.fs.joinpath(dir, path)
    if contents == false then
      vim.fn.delete(full)
    else
      vim.fn.mkdir(vim.fs.dirname(full), "p")
      local file = assert(io.open(full, "w"))
      file:write(contents)
      file:close()
    end
  end
end

--- Write files, commit them, and return the new commit's hash
---
---@param dir string
---@param files table<string, string|false>
---@param message string
---@return string
M.commit = function(dir, files, message)
  M.write(dir, files)
  M.git(dir, "add", "--all")
  M.git(dir, "commit", "--quiet", "--message", message)

  return M.git(dir, "rev-parse", "HEAD")
end

---@class review.test.History
---@field dir string
---@field c1 string Root commit: adds a.txt
---@field c2 string Changes a.txt, adds b.txt
---@field c3 string Changes b.txt
---@field c4 string Renames a.txt to c.txt, deletes b.txt

--- Create a repository with a short linear history
---
---@return review.test.History
M.history = function()
  local dir = M.repo()

  return {
    dir = dir,
    c1 = M.commit(dir, { ["a.txt"] = "one\n" }, "Add a"),
    c2 = M.commit(dir, { ["a.txt"] = "one\ntwo\n", ["b.txt"] = "bee\n" }, "Change a, add b"),
    c3 = M.commit(dir, { ["b.txt"] = "bee\nbuzz\n" }, "Change b"),
    c4 = M.commit(
      dir,
      { ["a.txt"] = false, ["b.txt"] = false, ["c.txt"] = "one\ntwo\n" },
      "Rename a to c, delete b"
    ),
  }
end

--- Start a child Neovim in a directory
---
---@param dir string
---@return table
M.child = function(dir)
  local child = MiniTest.new_child_neovim()
  child.restart({ "-u", M.init })
  child.cmd("cd " .. vim.fn.fnameescape(dir))
  child.o.cmdheight = 10

  return child
end

--- Open a git buffer in the child holding `git log --oneline` output
---
---@param child table
---@param dir string
---@param ... string Extra `git log` arguments
M.log_buffer = function(child, dir, ...)
  local lines = vim.split(M.git(dir, "log", "--oneline", ...), "\n")
  child.lua(
    [[
      local lines = ...
      vim.cmd.enew()
      vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
      vim.bo.buftype = "nofile"
      vim.bo.filetype = "git"
    ]],
    { lines }
  )

  return lines
end

--- Get the line number of a commit in a log buffer's lines
---
---@param lines string[]
---@param commit string
---@return integer
M.line_of = function(lines, commit)
  for i, line in ipairs(lines) do
    if vim.startswith(commit, line:match("^(%x+)") or "\0") then
      return i
    end
  end

  error("commit not found: " .. commit)
end

--- Get the branch checked out in a worktree, or `nil` when detached
---
---@param dir string
---@return string?
M.branch = function(dir)
  local result = vim
    .system({ "git", "-C", dir, "symbolic-ref", "--quiet", "--short", "HEAD" }, {
      text = true,
    })
    :wait()

  return result.code == 0 and vim.trim(result.stdout) or nil
end

return M
