---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.ai",
  dependencies = {
    "nvim-mini/mini.extra",
    {
      -- Only provides the `textobjects` queries consumed by mini.ai
      "nvim-treesitter/nvim-treesitter-textobjects",
      cond = require("tristan957.treesitter").is_cli_available(),
      branch = "main",
      dependencies = {
        "nvim-treesitter/nvim-treesitter",
      },
    },
  },
  event = { "BufNewFile", "BufReadPre" },
  config = function()
    local MiniAi = require("mini.ai")

    local MiniExtra = require("mini.extra")

    MiniAi.setup({
      custom_textobjects = {
        D = MiniExtra.gen_ai_spec.diagnostic(),
        G = MiniExtra.gen_ai_spec.buffer(),
        I = MiniExtra.gen_ai_spec.indent(),
        L = MiniExtra.gen_ai_spec.line(),
        N = MiniExtra.gen_ai_spec.number(),
      },
    })

    -- Injected languages without a `textobjects` query (like `comment`) make
    -- mini.ai raise an error instead of reporting no match
    ---@param captures table
    local function spec_treesitter(captures)
      local spec = MiniAi.gen_spec.treesitter(captures)

      return function(...)
        local ok, regions = pcall(spec, ...)

        return ok and regions or {}
      end
    end

    local custom_textobjects = {
      B = spec_treesitter({ a = "@block.outer", i = "@block.inner" }),
      c = spec_treesitter({ a = "@comment.outer", i = "@comment.inner" }),
      m = spec_treesitter({ a = "@function.outer", i = "@function.inner" }),
      k = spec_treesitter({ a = "@class.outer", i = "@class.inner" }),
    }

    vim.api.nvim_create_autocmd("FileType", {
      desc = "Add buffer local tree-sitter textobjects if and only if a parser and queries are available",
      callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match) or ev.match

        if
          require("tristan957.treesitter").has_parser(ev.match)
          and vim.treesitter.query.get(lang, "textobjects") ~= nil
        then
          vim.b[ev.buf].miniai_config = { custom_textobjects = custom_textobjects }
        else
          -- Clear any config from a previous filetype so that the treesitter
          -- textobjects don't linger after the filetype changes
          vim.b[ev.buf].miniai_config = nil
        end
      end,
    })
  end,
}
