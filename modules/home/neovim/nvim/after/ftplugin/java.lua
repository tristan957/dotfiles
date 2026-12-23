if vim.fn.executable("jdtls") == 1 then
  local root = require("tristan957.utils.java").root()

  require("jdtls").start_or_attach({
    cmd = {
      "jdtls",
      "-data",
      require("tristan957.utils.jdtls").data_dir(root),
    },
    root_dir = root,
  })
end
