local M = {}

---@alias TerraformFlavor "terraform" | "opentofu"

local LOCK_FILE = ".terraform.lock.hcl"

--- Which tool wrote the lock file, going by the registry of its providers.
--- Mixed lock files come from running tofu in a project that used to be
--- Terraform, so those count as OpenTofu.
---@param path string
---@return TerraformFlavor? # nil when the lock file has no providers or can't be read
local function lock_file_flavor(path)
  local ok, lines = pcall(vim.fn.readfile, path)
  if not ok then
    return nil
  end

  local contents = table.concat(lines, "\n")
  if contents:find("registry.opentofu.org", 1, true) ~= nil then
    return "opentofu"
  end

  if contents:find("registry.terraform.io", 1, true) ~= nil then
    return "terraform"
  end

  return nil
end

--- Work out whether a project uses Terraform or OpenTofu, preferring OpenTofu
--- when there is no clear sign of Terraform. A .tofu file is always OpenTofu,
--- as Terraform does not read them. For everything else the signs, in order:
---
--- 1. .terraform-version means Terraform (tfenv)
--- 2. .opentofu-version means OpenTofu (tofuenv)
--- 3. The registry of the providers in the lock file
---
--- Files are looked for in the directory of the path and its parents, up to
--- the root of the Git repository.
---@param path string File or directory
---@return TerraformFlavor
function M.flavor(path)
  if vim.endswith(path, ".tofu") then
    return "opentofu"
  end

  local dir = path
  if dir == "" then
    dir = vim.uv.cwd() or "."
  elseif vim.fn.isdirectory(dir) == 0 then
    dir = vim.fs.dirname(dir)
  end

  local git = vim.fs.root(dir, ".git")
  local opts = { upward = true, path = dir, limit = 1, stop = git and vim.fs.dirname(git) }

  if vim.fs.find(".terraform-version", opts)[1] ~= nil then
    return "terraform"
  end

  if vim.fs.find(".opentofu-version", opts)[1] ~= nil then
    return "opentofu"
  end

  local lock = vim.fs.find(LOCK_FILE, opts)[1]

  return lock and lock_file_flavor(lock) or "opentofu"
end

--- Create root_dir function for a given Terraform flavor
---@param flavor TerraformFlavor
---@return fun(bufnr: integer, on_dir: fun(root_dir?: string))
function M.root_dir(flavor)
  return function(bufnr, on_dir)
    if M.flavor(vim.api.nvim_buf_get_name(bufnr)) == flavor then
      on_dir(vim.fs.root(bufnr, { ".terraform", ".git" }))
    end
  end
end

return M
