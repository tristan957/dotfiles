vim.treesitter.query.add_directive("inject-go-tmpl!", function(_, _, bufnr, _, metadata)
  if type(bufnr) == "string" then
    return
  end

  -- Detect the language from the name without the template extension, e.g.
  -- values.yaml.tmpl is YAML and Makefile.tmpl is a Makefile
  local fname = vim.fs.basename(vim.api.nvim_buf_get_name(bufnr))
  local inner = fname:match("^(.+)%.%w+$")
  local ft = inner and vim.filetype.match({ filename = inner })
  if ft ~= nil then
    metadata["injection.language"] = ft
  end
end, {})
