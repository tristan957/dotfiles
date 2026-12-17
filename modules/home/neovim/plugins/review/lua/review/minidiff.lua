local M = {}

--- Create a mini.diff source that compares buffers against the active review's base
---
--- When a buffer's worktree has no active review, attaching fails so that mini.diff falls back
--- to the next source, like `MiniDiff.gen_source.git()`.
---
---@return table
---@nodiscard
M.source = function()
  return {
    name = "review",
    attach = function(buf)
      local state = require("review.state")
      if not state.any_active() then
        return false
      end

      local root, path = require("review").locate(buf)
      local review = root and state.get(root)
      if root == nil or path == nil or review == nil or not review.active then
        return false
      end

      local change = review.by_path[path]
      local base_path = (change and change.old_path) or path
      local text = require("review.git").show(root, review.base, base_path) or ""
      MiniDiff.set_ref_text(buf, text)
    end,
    apply_hunks = function()
      vim.notify("review: applying hunks is disabled during a review", vim.log.levels.WARN)
    end,
  }
end

return M
