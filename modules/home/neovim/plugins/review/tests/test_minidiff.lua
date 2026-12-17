local helpers = dofile("tests/helpers.lua")

local eq = MiniTest.expect.equality

local history, child, lines

local T = MiniTest.new_set({
  hooks = {
    pre_case = function()
      history = helpers.history()
      child = helpers.child(history.dir)
      child.lua([[
        local diff = require("mini.diff")
        diff.setup({
          source = { require("review.minidiff").source(), diff.gen_source.git() },
          delay = { text_change = 10 },
        })
      ]])
      lines = helpers.log_buffer(child, history.dir)
    end,
    post_case = function()
      child.stop()
    end,
  },
})

---@param commit string
local function review(commit)
  child.api.nvim_win_set_cursor(0, { helpers.line_of(lines, commit), 0 })
  child.cmd("Review")
end

--- Wait for mini.diff to settle on a source and return the buffer's data
---
---@param buf integer
---@param source string
---@return table
local function data(buf, source)
  return child.lua(
    [[
      local buf, source = ...
      vim.wait(2000, function()
        local data = MiniDiff.get_buf_data(buf)
        return data ~= nil and data.ref_text ~= nil
          and vim.b[buf].minidiff_summary ~= nil
          and vim.b[buf].minidiff_summary.source_name == source
      end, 10)
      local data = MiniDiff.get_buf_data(buf) or {}
      return { ref_text = data.ref_text, source = (vim.b[buf].minidiff_summary or {}).source_name }
    ]],
    { buf, source }
  )
end

---@param path string
---@return integer
local function open(path)
  child.cmd("split " .. path)
  local buf = child.api.nvim_get_current_buf()
  child.cmd("wincmd p")

  return buf
end

T["uses the git index without a review"] = function()
  local buf = open("c.txt")

  eq(data(buf, "git"), { ref_text = "one\ntwo\n", source = "git" })
end

T["compares against the review base"] = function()
  review(history.c3)
  local buf = open("b.txt")

  eq(data(buf, "review"), { ref_text = "bee\n", source = "review" })
end

T["uses an empty reference for added files"] = function()
  review(history.c2)
  local buf = open("b.txt")

  eq(data(buf, "review"), { ref_text = "\n", source = "review" })
end

T["compares a renamed file against its old path"] = function()
  review(history.c4)
  local buf = open("c.txt")
  eq(data(buf, "review").ref_text, "one\ntwo\n")
  eq(child.lua_get("MiniDiff.get_buf_data(...).hunks", { buf }), {})
end

T["reloads a deleted file and restores it when the review ends"] = function()
  local path = "sub/removed.txt"
  local added = helpers.commit(history.dir, { [path] = "one\ntwo\n" }, "Add nested file")
  local deleted = helpers.commit(history.dir, { [path] = false }, "Remove nested file")
  lines = helpers.log_buffer(child, history.dir)
  helpers.git(history.dir, "switch", "--detach", added)
  local buf = open(path)
  eq(data(buf, "git").ref_text, "one\ntwo\n")

  review(deleted)
  child.cmd("cfirst")
  eq(child.api.nvim_get_current_buf(), buf)
  eq(child.api.nvim_buf_get_lines(buf, 0, -1, false), { "" })
  eq(data(buf, "review").ref_text, "one\ntwo\n")
  eq(child.bo.modified, false)

  child.cmd("Review!")
  eq(child.api.nvim_buf_get_lines(buf, 0, -1, false), { "one", "two" })
  eq(data(buf, "git").ref_text, "one\ntwo\n")
end

T["refreshes open buffers when the review changes"] = function()
  review(history.c3)
  local buf = open("a.txt")
  eq(data(buf, "review"), { ref_text = "one\ntwo\n", source = "review" })

  review(history.c2)
  eq(data(buf, "review"), { ref_text = "one\n", source = "review" })
end

T["falls back to the git index after the review ends"] = function()
  helpers.git(history.dir, "switch", "--quiet", "--detach", history.c3)
  review(history.c2)
  local buf = open("b.txt")
  eq(data(buf, "review"), { ref_text = "\n", source = "review" })

  child.cmd("Review!")
  eq(data(buf, "git"), { ref_text = "bee\nbuzz\n", source = "git" })
end

T["disables applying hunks during a review"] = function()
  review(history.c3)
  local buf = open("b.txt")
  eq(data(buf, "review").source, "review")

  child.lua("MiniDiff.do_hunks(...)", { buf, "apply" })

  eq(child.cmd_capture("messages"):find("applying hunks is disabled", 1, true) ~= nil, true)
  eq(helpers.git(history.dir, "diff", "--cached", "--name-only"), "")
end

T["ignores other worktrees"] = function()
  local other = helpers.history()
  review(history.c3)
  local buf = open(vim.fs.joinpath(other.dir, "c.txt"))

  eq(data(buf, "git"), { ref_text = "one\ntwo\n", source = "git" })
end

return T
