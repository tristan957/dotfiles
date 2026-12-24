local helpers = dofile("tests/helpers.lua")

local expect, eq = MiniTest.expect, MiniTest.expect.equality

local history, child, lines

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      history = helpers.history()
      child = helpers.child(history.dir)
      lines = helpers.log_buffer(child, history.dir)
    end,
    post_case = function()
      child.stop()
    end,
  },
})

---@return string
local function head()
  return helpers.git(history.dir, "rev-parse", "HEAD")
end

---@return string[]
local function quickfix()
  return child.lua_get([[vim.tbl_map(function(item)
    return vim.fs.basename(vim.api.nvim_buf_get_name(item.bufnr)) .. " " .. item.text
  end, vim.fn.getqflist())]])
end

---@param commit string
local function review(commit)
  child.api.nvim_win_set_cursor(0, { helpers.line_of(lines, commit), 0 })
  child.cmd("Review")
end

T["reviews the commit under the cursor"] = function()
  review(history.c2)

  eq(head(), history.c2)
  eq(helpers.branch(history.dir), nil)
  eq(child.lua_get("require('review').base()"), history.c1)
  eq(quickfix(), { "a.txt M", "b.txt A" })
  eq(
    child.lua_get("vim.fn.getqflist({ title = 0 }).title"),
    string.format(
      "Review %s..%s",
      helpers.git(history.dir, "rev-parse", "--short", history.c1),
      helpers.git(history.dir, "rev-parse", "--short", history.c2)
    )
  )
end

T["reviews a root commit against the empty tree"] = function()
  review(history.c1)

  eq(head(), history.c1)
  eq(child.lua_get("require('review').base()"), "4b825dc642cb6eb9a060e54bf8d69288fbee4904")
  eq(quickfix(), { "a.txt A" })
end

T["shows renames in the quickfix list"] = function()
  review(history.c4)

  eq(quickfix(), { "b.txt D", "c.txt R a.txt -> c.txt" })
end

T["refuses a shallow boundary without detaching"] = function()
  local clone = vim.fn.tempname()
  helpers.git(history.dir, "clone", "-q", "--depth=1", "file://" .. history.dir, clone)
  child.cmd("cd " .. vim.fn.fnameescape(clone))
  helpers.log_buffer(child, clone)
  expect.error(function()
    child.cmd("1Review")
  end, "fetch the missing history")

  eq(helpers.branch(clone), "main")
  eq(child.lua_get("require('review').base()"), vim.NIL)
end

T["reviews a range of commits"] = function()
  local first, last = helpers.line_of(lines, history.c3), helpers.line_of(lines, history.c2)
  child.cmd(string.format("%d,%dReview", math.min(first, last), math.max(first, last)))

  eq(head(), history.c3)
  eq(child.lua_get("require('review').base()"), history.c1)
  eq(quickfix(), { "a.txt M", "b.txt A" })
end

T["warns about non-contiguous ranges"] = function()
  lines = helpers.log_buffer(child, history.dir, "--no-walk", history.c3, history.c1)
  child.cmd("1,2Review")

  eq(head(), history.c3)
  eq(child.lua_get("require('review').base()"), "4b825dc642cb6eb9a060e54bf8d69288fbee4904")
  eq(child.cmd_capture("messages"):find("not contiguous", 1, true) ~= nil, true)
end

T["reviews from the full log format"] = function()
  local log = vim.split(helpers.git(history.dir, "log"), "\n")
  child.api.nvim_buf_set_lines(0, 0, -1, false, log)

  for i, line in ipairs(log) do
    if line:find("Change a, add b", 1, true) then
      child.api.nvim_win_set_cursor(0, { i, 0 })
      break
    end
  end
  child.cmd("Review")

  eq(head(), history.c2)
end

T["refuses to switch with uncommitted changes"] = function()
  helpers.write(history.dir, { ["c.txt"] = "dirty\n" })
  expect.error(function()
    review(history.c2)
  end, "uncommitted changes")

  eq(head(), history.c4)
  eq(helpers.branch(history.dir), "main")
  eq(child.lua_get("require('review').base()"), vim.NIL)
end

T["refuses to switch with unsaved buffers"] = function()
  child.cmd("edit c.txt")
  child.api.nvim_buf_set_lines(0, 0, -1, false, { "unsaved" })
  child.cmd("buffer #")
  expect.error(function()
    review(history.c2)
  end, "unsaved changes in c.txt")

  eq(head(), history.c4)
end

T["protects ignored files when starting and ending a review"] = function()
  local dir = history.dir
  local ignored = helpers.commit(dir, { ["c.txt"] = false, [".gitignore"] = "c.txt\n" }, "Ignore c")
  lines = helpers.log_buffer(child, dir)
  helpers.write(dir, { ["c.txt"] = "local\n" })
  expect.error(function()
    review(history.c4)
  end, "c.txt")
  eq(head(), ignored)
  eq(vim.fn.readfile(dir .. "/c.txt"), { "local" })

  helpers.write(dir, { ["c.txt"] = false })
  helpers.git(dir, "switch", "-c", "tracked", history.c4)
  review(ignored)
  helpers.write(dir, { ["c.txt"] = "keep me\n" })
  expect.error(function()
    child.cmd("Review!")
  end, "c.txt")
  eq(head(), ignored)
  eq(child.lua_get("require('review').base()"), history.c4)
  eq(vim.fn.readfile(dir .. "/c.txt"), { "keep me" })
end

T["requires a git buffer"] = function()
  child.cmd("enew")
  expect.error(function()
    child.cmd("Review")
  end, "needs a git buffer")

  eq(head(), history.c4)
end

T["toggles the review"] = function()
  review(history.c2)

  child.cmd("Review!")
  eq(helpers.branch(history.dir), "main")
  eq(head(), history.c4)
  eq(child.lua_get("require('review').base()"), vim.NIL)

  child.cmd("Review!")
  eq(head(), history.c2)
  eq(child.lua_get("require('review').base()"), history.c1)

  child.cmd("Review!")
  eq(helpers.branch(history.dir), "main")
end

T["returns to the original branch after reviewing several commits"] = function()
  review(history.c2)
  review(history.c3)
  child.cmd("Review!")

  eq(helpers.branch(history.dir), "main")
  eq(head(), history.c4)
end

T["returns to a detached HEAD"] = function()
  helpers.git(history.dir, "switch", "--quiet", "--detach", history.c3)
  review(history.c2)
  child.cmd("Review!")

  eq(helpers.branch(history.dir), nil)
  eq(head(), history.c3)
end

T["has nothing to resume without a review"] = function()
  child.cmd("Review!")

  eq(head(), history.c4)
  eq(child.cmd_capture("messages"):find("no review to resume", 1, true) ~= nil, true)
end

T["reloads open buffers"] = function()
  review(history.c3)
  child.cmd("split b.txt")
  local buf = child.api.nvim_get_current_buf()
  child.cmd("wincmd p")
  eq(child.api.nvim_buf_get_lines(buf, 0, -1, false), { "bee", "buzz" })

  review(history.c2)
  eq(child.api.nvim_buf_get_lines(buf, 0, -1, false), { "bee" })
end

T["fires events"] = function()
  child.lua([[
    _G.events = {}
    vim.api.nvim_create_autocmd("User", {
      pattern = { "ReviewStart", "ReviewEnd" },
      callback = function(event)
        table.insert(_G.events, { event.match, event.data.head, event.data.base, event.data.root })
      end,
    })
  ]])

  review(history.c3)
  child.cmd("Review!")
  child.cmd("Review!")

  eq(child.lua_get("_G.events"), {
    { "ReviewStart", history.c3, history.c2, history.dir },
    { "ReviewEnd", history.c3, history.c2, history.dir },
    { "ReviewStart", history.c3, history.c2, history.dir },
  })
end

T["does not fire events when refusing to start"] = function()
  child.lua([[
    _G.events = 0
    vim.api.nvim_create_autocmd("User", {
      pattern = "ReviewStart",
      callback = function()
        _G.events = _G.events + 1
      end,
    })
  ]])

  helpers.write(history.dir, { ["c.txt"] = "dirty\n" })
  pcall(review, history.c2)

  eq(child.lua_get("_G.events"), 0)
end

--- Commit a submodule `lib`, then move it forward in a second commit
---
---@return string added Commit that adds the submodule
---@return string moved Commit that moves the submodule pointer
local function submodule_history()
  local lib = helpers.repo()
  helpers.commit(lib, { ["lib.txt"] = "one\n" }, "Add lib")

  helpers.git(
    history.dir,
    "-c",
    "protocol.file.allow=always",
    "submodule",
    "--quiet",
    "add",
    lib,
    "lib"
  )
  local added = helpers.commit(history.dir, {}, "Add submodule")

  local checkout = vim.fs.joinpath(history.dir, "lib")
  helpers.git(checkout, "config", "user.name", "Review Test")
  helpers.git(checkout, "config", "user.email", "review@example.com")
  helpers.git(checkout, "config", "commit.gpgSign", "false")
  helpers.commit(checkout, { ["lib.txt"] = "two\n" }, "Change lib")
  local moved = helpers.commit(history.dir, {}, "Move submodule")

  lines = helpers.log_buffer(child, history.dir)

  return added, moved
end

T["switches back across a submodule pointer change"] = function()
  local added, moved = submodule_history()

  review(added)
  eq(head(), added)

  child.cmd("Review!")
  eq(head(), moved)
  eq(helpers.branch(history.dir), "main")
  eq(child.cmd_capture("messages"):find("submodules are not updated", 1, true) ~= nil, true)
end

T["refuses to switch with a staged submodule change"] = function()
  local added, moved = submodule_history()
  local checkout = vim.fs.joinpath(history.dir, "lib")
  helpers.git(checkout, "checkout", "--quiet", "HEAD^")
  helpers.git(history.dir, "add", "lib")

  expect.error(function()
    review(added)
  end, "uncommitted changes")

  eq(head(), moved)
end

T["inserts the review base on the command line"] = function()
  child.lua([[vim.keymap.set("c", "<C-r><C-b>", "<Plug>(review-insert-base)")]])

  child.type_keys(":", "<C-r><C-b>")
  eq(child.fn.getcmdline(), "")
  child.type_keys("<Esc>")

  review(history.c2)
  child.type_keys(":", "<C-r><C-b>")
  eq(child.fn.getcmdline(), helpers.git(history.dir, "rev-parse", "--short", history.c1))
  child.type_keys("<Esc>")
end

return T
