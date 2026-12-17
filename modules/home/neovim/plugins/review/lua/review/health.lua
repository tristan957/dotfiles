local M = {}

M.check = function()
  vim.health.start("review")

  if vim.fn.executable("git") == 1 then
    local version = vim.system({ "git", "--version" }, { text = true }):wait().stdout or ""
    vim.health.ok(vim.trim(version))
  else
    vim.health.error("git is not executable")
  end

  if vim.fn.exists("*FugitiveParse") == 1 then
    vim.health.ok("vim-fugitive is loaded")
  else
    vim.health.info("vim-fugitive is not loaded")
  end

  local MiniDiff = _G.MiniDiff
  if MiniDiff == nil then
    vim.health.warn("mini.diff is not set up")
    return
  end

  local sources = MiniDiff.config.source
  if sources ~= nil and sources.attach ~= nil then
    sources = { sources }
  end

  for _, source in ipairs(sources or {}) do
    if source.name == "review" then
      vim.health.ok("mini.diff uses the review source")
      return
    end
  end

  vim.health.warn(
    "mini.diff does not use the review source",
    { 'Add require("review.minidiff").source() to the `source` list of mini.diff' }
  )
end

return M
