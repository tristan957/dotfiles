local helpers = dofile("tests/helpers.lua")
local commit = require("review.commit")

local expect, eq = MiniTest.expect, MiniTest.expect.equality

local T = MiniTest.new_set()

T["hash()"] = MiniTest.new_set()

T["hash()"]["reads --oneline lines"] = function()
  eq(commit.hash("bb690f2f040 Add a GUC"), "bb690f2f040")
  eq(commit.hash("bb690f2f040 (HEAD -> main, origin/main) Add a GUC"), "bb690f2f040")
end

T["hash()"]["reads --graph lines"] = function()
  eq(commit.hash("*   bb690f2f040 Merge"), "bb690f2f040")
  eq(commit.hash("| * cf59aa61185 Add a GUC"), "cf59aa61185")
  eq(commit.hash("|/  cf59aa61185 Add a GUC"), "cf59aa61185")
end

T["hash()"]["reads commit headers of the full format"] = function()
  eq(
    commit.hash("commit bb690f2f040af95116d2e53f47c6744c196f0746"),
    "bb690f2f040af95116d2e53f47c6744c196f0746"
  )
  eq(
    commit.hash("* commit bb690f2f040af95116d2e53f47c6744c196f0746 (HEAD)"),
    "bb690f2f040af95116d2e53f47c6744c196f0746"
  )
end

T["hash()"]["ignores lines without a hash"] = function()
  eq(commit.hash("Author: Review Test <review@example.com>"), nil)
  eq(commit.hash("    added a test"), nil)
  eq(commit.hash("|\\  "), nil)
  eq(commit.hash("abc123 is too short"), nil)
  eq(commit.hash("deadbeefcafe-not-a-hash"), nil)
end

T["from_buffer()"] = MiniTest.new_set({
  hooks = {
    pre_case = function()
      vim.cmd.enew()
      vim.bo.buftype = "nofile"
    end,
    post_case = function()
      vim.cmd("bwipeout!")
    end,
  },
})

local log = {
  "commit 1111111111111111111111111111111111111111",
  "Author: Review Test <review@example.com>",
  "",
  "    Second",
  "",
  "commit 2222222222222222222222222222222222222222",
  "Author: Review Test <review@example.com>",
  "",
  "    First",
}

T["from_buffer()"]["uses the hash on each line of a range"] = function()
  vim.api.nvim_buf_set_lines(
    0,
    0,
    -1,
    false,
    { "1111111 Third", "2222222 Second", "3333333 First" }
  )
  eq(commit.from_buffer(0, 1, 2, true), { "1111111", "2222222" })
end

T["from_buffer()"]["finds the commit header above the cursor"] = function()
  vim.api.nvim_buf_set_lines(0, 0, -1, false, log)
  eq(commit.from_buffer(0, 4, 4, false), { "1111111111111111111111111111111111111111" })
  eq(commit.from_buffer(0, 9, 9, false), { "2222222222222222222222222222222222222222" })
end

T["from_buffer()"]["does not search upward for explicit ranges"] = function()
  vim.api.nvim_buf_set_lines(0, 0, -1, false, log)
  eq(commit.from_buffer(0, 2, 4, true), {})
end

T["from_buffer()"]["reads Fugitive commit buffers"] = function()
  if vim.env.REVIEW_TEST_FUGITIVE == nil then
    MiniTest.skip("vim-fugitive is not available")
  end

  local history = helpers.history()
  local child = helpers.child(history.dir)
  child.cmd("Gedit " .. history.c2)

  eq(child.bo.filetype, "git")
  eq(child.lua_get("require('review.commit').from_buffer(0, 1, 1, false)"), { history.c2 })
  expect.no_error(child.stop)
end

return T
