local M = {}

--- Return the root directory of a Java project
---@return string
---@nodiscard
M.root = function()
  return vim.fs.root(0, {
    { "gradlew", "mvnw", ".git" },
    {
      "pom.xml",
      "build.gradle",
      "build.gradle.kts",
      "build.xml",
      "settings.gradle",
      "settings.gradle.kts",
    },
  }) or vim.fn.getcwd()
end

return M
