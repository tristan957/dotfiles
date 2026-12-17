---@class review.Original
---@field branch? string Branch that was checked out before the review
---@field commit string Commit that was checked out before the review

---@class review.State
---@field head string Commit under review
---@field base string Commit (or tree) that the review compares against
---@field original review.Original Where to return to when the review ends
---@field active boolean Whether the review is currently checked out
---@field by_path table<string, review.Change> Changes indexed by quickfix path

local M = {}

---@type table<string, review.State>
local reviews = {}

--- Get the review state of a worktree
---
---@param root string Worktree root
---@return review.State?
---@nodiscard
M.get = function(root)
  return reviews[root]
end

--- Set the review state of a worktree
---
---@param root string Worktree root
---@param state review.State?
M.set = function(root, state)
  reviews[root] = state
end

--- Check whether any worktree has an active review
---
---@return boolean
---@nodiscard
M.any_active = function()
  for _, state in pairs(reviews) do
    if state.active then
      return true
    end
  end

  return false
end

return M
