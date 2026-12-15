---@class (exact) ProjectSettingsOpts
---@field runtimepaths { [string]: string } Mapping from project directory to absolute runtimepath

local opts = vim.g.project_settings_opts --[[@as ProjectSettingsOpts?]]

if opts == nil or opts.runtimepaths == nil then
  return
end

local cwd = vim.uv.fs_realpath(vim.uv.cwd() or "")
if cwd == nil then
  return
end

local rtp = nil

for project, path in pairs(opts.runtimepaths) do
  if vim.fs.relpath(project, cwd) ~= nil then
    rtp = path
    break
  end
end

if rtp == nil then
  return
end

vim.opt.runtimepath:append(rtp)

-- Neovim only sources filetype.lua files on the runtimepath at startup, so
-- source the project's one by hand
local filetype = vim.fs.joinpath(rtp, "filetype.lua")
if vim.uv.fs_stat(filetype) ~= nil then
  dofile(filetype)
end

vim.notify("Loaded runtimepath", vim.log.levels.INFO, {
  title = "Project Settings",
})
