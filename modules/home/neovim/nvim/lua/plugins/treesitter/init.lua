---@module "lazy"
---@module "nvim-treesitter"
---@module "treesitter-context"

local group = vim.api.nvim_create_augroup("tristan957_treesitter", { clear = true })

---@type LazySpec
return {
  {
    "nvim-treesitter/nvim-treesitter",
    cond = require("tristan957.treesitter").is_cli_available(),
    build = ":TSUpdate",
    dependencies = {
      "bezhermoso/tree-sitter-ghostty",
    },
    ---@type TSConfig | {}
    opts = {},
    config = function(_, opts)
      require("nvim-treesitter").setup(opts)

      vim.api.nvim_create_autocmd("User", {
        pattern = "TSUpdate",
        callback = function()
          require("nvim-treesitter.parsers").ghactions = {
            tier = 0,
            install_info = {
              url = "https://github.com/rmuir/tree-sitter-ghactions",
              revision = "main",
              queries = "queries",
            },
          }
          require("nvim-treesitter.parsers").tmux = {
            tier = 0,
            install_info = {
              url = "https://github.com/Freed-Wu/tree-sitter-tmux",
              revision = "main",
              queries = "queries",
            },
          }
          require("nvim-treesitter.parsers").tmuxf = {
            tier = 0,
            install_info = {
              url = "https://github.com/Freed-Wu/tree-sitter-tmuxf",
              revision = "main",
              queries = "queries",
            },
          }
        end,
      })

      require("nvim-treesitter").install({
        "arduino",
        "asm",
        "awk",
        "bash",
        "c",
        "c_sharp",
        "cmake",
        "comment",
        "cpp",
        "css",
        "csv",
        "desktop",
        "dhall",
        "diff",
        "disassembly",
        --This grammar sucks ass
        --"dockerfile",
        "doxygen",
        "dtd",
        "editorconfig",
        "fish",
        "fortran",
        "ghactions",
        "git_config",
        "git_rebase",
        "gitattributes",
        "gitcommit",
        "gitignore",
        "gleam",
        "glsl",
        "gn",
        "go",
        "gomod",
        "gosum",
        "gotmpl",
        "gowork",
        "gpg",
        "graphql",
        "hare",
        "hcl",
        "helm",
        "html",
        "http",
        "ini",
        "java",
        "javadoc",
        "javascript",
        "jjdescription",
        "jq",
        "jsdoc",
        "json",
        "json5",
        "jsonnet",
        "just",
        "kcl",
        "kconfig",
        "kdl",
        "linkerscript",
        "lua",
        "luadoc",
        "luap",
        "luau",
        "make",
        "markdown",
        "markdown_inline",
        "mermaid",
        "meson",
        "nginx",
        "ninja",
        "nix",
        "nu",
        "objdump",
        "passwd",
        "pem",
        "perl",
        "pkl",
        "po",
        "powershell",
        "printf",
        "prisma",
        "promql",
        "proto",
        "properties",
        "prql",
        "psv",
        "pymanifest",
        "python",
        "ql",
        "query",
        "readline",
        "regex",
        "requirements",
        "robots_txt",
        "ron",
        "rst",
        "rust",
        "scfg",
        "scss",
        "scheme",
        "sql",
        "ssh_config",
        "starlark",
        "strace",
        "superhtml",
        "svelte",
        "sway",
        "swift",
        "terraform",
        "tmux",
        "tmuxf",
        "toml",
        "tsv",
        "tsx",
        "typescript",
        "typst",
        "vhs",
        "vim",
        "vimdoc",
        "xml",
        "yaml",
        "zig",
        "ziggy",
        "ziggy_schema",
        "zsh",
      }, {
        summary = false,
      } --[[@as InstallOptions]])

      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        callback = function(ev)
          local filetype = ev.match

          if not require("tristan957.treesitter").has_parser(filetype) then
            return
          end

          vim.bo[ev.buf].indentexpr = "v:lua.require('nvim-treesitter').indentexpr()"
          --Rely on treesitter for indentation
          vim.bo[ev.buf].smartindent = false
          vim.wo[0][0].foldexpr = "v:lua.vim.treesitter.foldexpr()"
          vim.wo[0][0].foldmethod = "expr"

          vim.treesitter.start(ev.buf)
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-context",
    cond = require("tristan957.treesitter").is_cli_available(),
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
    },
    event = { "BufNewFile", "BufReadPre" },
    ---@type TSContext.UserConfig
    opts = {
      separator = "─",
      on_attach = function(bufnr)
        -- Do not attach if there is no treesitter parser for the filetype
        return require("tristan957.treesitter").has_parser(vim.bo[bufnr].filetype)
      end,
    },
    config = function(_, opts)
      local context = require("treesitter-context")

      context.setup(opts)

      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        desc = "Add buffer local keymaps for interacting with nvim-treesitter-context",
        callback = function(ev)
          if not require("tristan957.treesitter").has_parser(vim.bo[ev.buf].filetype) then
            return
          end

          vim.keymap.set(
            "n",
            "<C-w>C",
            context.toggle,
            { buffer = ev.buf, desc = "Toggle context" }
          )
          vim.keymap.set("n", "gC", function()
            context.go_to_context(vim.v.count1)
          end, { buffer = ev.buf, silent = true, desc = "Go to to context" })
        end,
      })
    end,
  },
}
