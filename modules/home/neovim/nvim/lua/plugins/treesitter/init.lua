---@module "lazy"
---@module "nvim-treesitter"
---@module "nvim-treesitter-textobjects"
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
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    cond = require("tristan957.treesitter").is_cli_available(),
    branch = "main",
    dependencies = {
      "nvim-treesitter/nvim-treesitter",
    },
    event = "VeryLazy",
    ---@type TSTextObjects.UserConfig
    opts = {
      select = {
        lookahead = true,
        selection_modes = {
          ["@class.outer"] = "<c-v>",
          ["@function.outer"] = "V",
          ["@parameter.outer"] = "v",
        },
        include_surrounding_whitespace = function(_)
          return false
        end,
      },
    },
    init = function()
      -- Disable entire built-in ftplugin mappings to avoid conflicts.
      --vim.g.no_plugin_maps = true
    end,
    config = function(_, opts)
      require("nvim-treesitter-textobjects").setup(opts)

      vim.api.nvim_create_autocmd("FileType", {
        group = group,
        desc = "Attach nvim-treesitter-textobjects if and only if a parser is available",
        callback = function(ev)
          if not require("tristan957.treesitter").has_parser(vim.bo[ev.buf].filetype) then
            return
          end

          local ts_repeat_move = require("nvim-treesitter-textobjects.repeatable_move")

          ---@param lhs string
          ---@param query_string string
          ---@param query_group string
          local add_textobject_keymap = function(lhs, query_string, query_group)
            vim.keymap.set({ "x", "o" }, lhs, function()
              require("nvim-treesitter-textobjects.select").select_textobject(
                query_string,
                query_group
              )
            end, { buffer = ev.buf })
          end

          add_textobject_keymap("ab", "@block.outer", "textobjects")
          add_textobject_keymap("ib", "@block.inner", "textobjects")
          add_textobject_keymap("ac", "@comment.outer", "textobjects")
          add_textobject_keymap("ic", "@comment.inner", "textobjects")
          add_textobject_keymap("am", "@function.outer", "textobjects")
          add_textobject_keymap("im", "@function.inner", "textobjects")
          add_textobject_keymap("ak", "@class.outer", "textobjects")
          add_textobject_keymap("ik", "@class.inner", "textobjects")
          add_textobject_keymap("aS", "@local.scope", "locals")

          -- Repeat movement with ; and ,
          -- ensure ; goes forward and , goes backward regardless of the last direction
          vim.keymap.set({ "n", "x", "o" }, ";", ts_repeat_move.repeat_last_move_next)
          vim.keymap.set({ "n", "x", "o" }, ",", ts_repeat_move.repeat_last_move_previous)

          -- vim way: ; goes to the direction you were moving.
          --vim.keymap.set({ "n", "x", "o" }, ";", ts_repeat_move.repeat_last_move)
          --vim.keymap.set({ "n", "x", "o" }, ",", ts_repeat_move.repeat_last_move_opposite)

          -- Repeatable f, F, t, T expressions
          vim.keymap.set({ "n", "x", "o" }, "f", ts_repeat_move.builtin_f_expr, { expr = true })
          vim.keymap.set({ "n", "x", "o" }, "F", ts_repeat_move.builtin_F_expr, { expr = true })
          vim.keymap.set({ "n", "x", "o" }, "t", ts_repeat_move.builtin_t_expr, { expr = true })
          vim.keymap.set({ "n", "x", "o" }, "T", ts_repeat_move.builtin_T_expr, { expr = true })
        end,
      })
    end,
  },
}
