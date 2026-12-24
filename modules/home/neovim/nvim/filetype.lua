vim.filetype.add({
  extension = {
    gotmpl = "gotmpl",
    h = function(path, bufnr)
      -- Try to be a little intelligent when determining if a .h file is C++ or C

      -- If a .cc or .cpp file with the same basename exists next to this
      -- header file, assume the header is C++.
      local stem = vim.fn.fnamemodify(path, ":r")
      if
        vim.uv.fs_stat(string.format("%s.cc", stem))
        or vim.uv.fs_stat(string.format("%s.cpp", stem))
      then
        return "cpp"
      end

      if bufnr == nil or not vim.api.nvim_buf_is_loaded(bufnr) then
        return "c"
      end

      -- If the header file contains C++ specific keywords, assume it is
      -- C++
      local pattern = string.format(
        [[\C\%%(%s\)]],
        table.concat({
          [[^#include <[^>.]\+>$]],
          [[\<constexpr\>]],
          [[\<consteval\>]],
          [[\<extern "C"\>]],
          "^class\\> [A-Z]",
          [[^\s*using\>]],
          [[\<template\>\s*<]],
          [[\<std::]],
        }, "\\|")
      )
      local found = vim.api.nvim_buf_call(bufnr, function()
        return vim.fn.search(pattern, "nw")
      end)

      return found ~= 0 and "cpp" or "c"
    end,
    k = "kcl",
    out = "output",
    plist = "xml",
    scfg = "scfg",
    ssh = "sshconfig",
    tf = "terraform",
    tmpl = "gotmpl",
    tofu = "opentofu",
  },
  filename = {
    [".clang-format"] = "yaml",
    [".clang-tidy"] = "yaml",
    [".envrc"] = "sh",
    [".mcp.json"] = "jsonc",
    ["dep5"] = "debian-copyright",
    ["devcontainer.json"] = "jsonc",
    ["devenv.lock"] = "json",
    ["hse.conf"] = "json",
    ["kvdb.conf"] = "json",
    ["kvdb.meta"] = "json",
    ["kvdb.pid"] = "json",
    ["mcp.json"] = "jsonc",
    ["poetry.lock"] = "toml",
    ["Tiltfile"] = "tiltfile",
  },
  pattern = {
    [".*/aerc/accounts%.conf"] = "ini",
    [".*/aerc/aerc%.conf"] = "ini",
    [".*/aerc/signatures/.*"] = "aerc-signature",
    [".*/aerc/templates/.*"] = "aerc-template",
    [".*/git/config/config"] = "gitconfig",
    [".*/git/config/.*%.config"] = "gitconfig",
    [".*config/containers/containers%.conf"] = "toml",
    [".*config/containers/containers%.conf.d/.*.conf"] = "toml",
    [".*config/environment%.d/.*%.conf"] = "systemd",
    [".*config/hut/config"] = "scfg",
    ["%.env.*"] = "sh",
    [".*/%.vscode/extensions%.json"] = "jsonc",
    [".*/%.vscode/settings%.json"] = "jsonc",
    [".*/%.vscode/tasks%.json"] = "jsonc",
    ["helmfile-.*"] = "helm",
    ["openapi.*%.ya?ml"] = "yaml.openapi",
    ["openapi.*%.json"] = "json.openapi",
    [".*/specs/.*%.spec"] = "postgres_spec",
    [".*/templates/.*%.tpl"] = "helm",
    [".*/templates/.*%.txt"] = "helm",
    [".*/templates/.*%.ya?ml"] = "helm",
    [".*%.%d%.scd"] = "scdoc",
    [".*%.jsonnet.TEMPLATE"] = "jsonnet",
    [".*%.libsonnet.TEMPLATE"] = "jsonnet",
  },
})
