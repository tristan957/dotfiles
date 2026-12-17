local helpers = dofile("tests/helpers.lua")
local git = require("review.git")

local eq = MiniTest.expect.equality

local T = MiniTest.new_set()

T["toplevel()"] = function()
  local history = helpers.history()
  vim.fn.mkdir(vim.fs.joinpath(history.dir, "sub"), "p")

  eq(git.toplevel(vim.fs.joinpath(history.dir, "sub")), history.dir)
  eq(git.toplevel(assert(vim.uv.fs_realpath(vim.fn.fnamemodify(history.dir, ":h")))), nil)
end

T["commit()"] = function()
  local history = helpers.history()

  eq(git.commit(history.dir, history.c2:sub(1, 7)), history.c2)
  eq(git.commit(history.dir, "HEAD"), history.c4)
  eq(git.commit(history.dir, "does-not-exist"), nil)
end

T["parent()"] = function()
  local history = helpers.history()

  eq(git.parent(history.dir, history.c2), history.c1)
  eq(git.parent(history.dir, history.c1), nil)
end

T["empty_tree()"] = function()
  local history = helpers.history()

  eq(git.empty_tree(history.dir), "4b825dc642cb6eb9a060e54bf8d69288fbee4904")
end

T["is_ancestor()"] = function()
  local history = helpers.history()

  eq(git.is_ancestor(history.dir, history.c1, history.c3), true)
  eq(git.is_ancestor(history.dir, history.c3, history.c1), false)
  eq(git.is_ancestor(history.dir, history.c2, history.c2), true)
end

T["count()"] = function()
  local history = helpers.history()

  eq(git.count(history.dir, history.c1, history.c3), 2)
  eq(git.count(history.dir, nil, history.c3), 3)
end

T["is_dirty()"] = function()
  local history = helpers.history()
  eq(git.is_dirty(history.dir), false)

  helpers.write(history.dir, { ["untracked.txt"] = "new\n" })
  eq(git.is_dirty(history.dir), false)

  helpers.write(history.dir, { ["c.txt"] = "changed\n" })
  eq(git.is_dirty(history.dir), true)
end

T["current()"] = function()
  local history = helpers.history()
  eq(git.current(history.dir), { branch = "main", commit = history.c4 })

  helpers.git(history.dir, "switch", "--quiet", "--detach", history.c2)
  eq(git.current(history.dir), { commit = history.c2 })
end

T["switch()"] = function()
  local history = helpers.history()

  eq(git.switch(history.dir, history.c2), true)
  eq(helpers.branch(history.dir), nil)
  eq(git.commit(history.dir, "HEAD"), history.c2)

  eq(git.switch(history.dir, { branch = "main", commit = history.c4 }), true)
  eq(helpers.branch(history.dir), "main")

  eq(git.switch(history.dir, { commit = history.c3 }), true)
  eq(helpers.branch(history.dir), nil)
  eq(git.commit(history.dir, "HEAD"), history.c3)

  local ok, err = git.switch(history.dir, "does-not-exist")
  eq(ok, false)
  eq(type(err), "string")
end

T["show()"] = function()
  local history = helpers.history()

  eq(git.show(history.dir, history.c2, "a.txt"), "one\ntwo\n")
  eq(git.show(history.dir, history.c1, "b.txt"), nil)
  eq(git.show(history.dir, git.empty_tree(history.dir), "a.txt"), nil)
end

T["changes()"] = function()
  local history = helpers.history()

  eq(git.changes(history.dir, history.c1, history.c2), {
    { status = "M", path = "a.txt" },
    { status = "A", path = "b.txt" },
  })
  eq(git.changes(history.dir, history.c3, history.c4), {
    { status = "D", path = "b.txt" },
    { status = "R", old_path = "a.txt", path = "c.txt" },
  })
  eq(git.changes(history.dir, git.empty_tree(history.dir), history.c1), {
    { status = "A", path = "a.txt" },
  })
end

return T
