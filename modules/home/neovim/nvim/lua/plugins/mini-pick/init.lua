---@module "lazy"

---@type LazySpec
return {
  "nvim-mini/mini.pick",
  lazy = false,
  cond = function()
    return vim.g.picker == "mini.pick"
  end,
  dependencies = {
    "nvim-mini/mini.extra",
    "nvim-mini/mini.icons",
    "nvim-mini/mini.visits",
  },
  config = function()
    local MiniPick = require("mini.pick")
    local MiniExtra = require("mini.extra")

    MiniPick.setup({
      mappings = {
        send_to_quickfix = {
          char = "<C-q>",
          func = function()
            local matches = MiniPick.get_picker_matches()
            if matches == nil then
              return
            end

            local items = #matches.marked > 0 and matches.marked or matches.all
            MiniPick.default_choose_marked(items, { list_type = "quickfix" })

            return true
          end,
        },
        send_to_loclist = {
          char = "<M-q>",
          func = function()
            local matches = MiniPick.get_picker_matches()
            if matches == nil then
              return
            end

            local items = #matches.marked > 0 and matches.marked or matches.all
            MiniPick.default_choose_marked(items, { list_type = "location" })

            return true
          end,
        },
      },
      window = {
        config = function()
          local height = math.floor(0.618 * vim.o.lines)
          local width = math.floor(0.618 * vim.o.columns)

          return {
            anchor = "NW",
            height = height,
            width = width,
            row = math.floor(0.5 * (vim.o.lines - height)),
            col = math.floor(0.5 * (vim.o.columns - width)),
          }
        end,
      },
    })

    local function map(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { desc = desc })
    end

    map("<leader>b", MiniPick.builtin.buffers, "Open buffer")
    map("<leader>c", function()
      MiniExtra.pickers.history({ scope = ":" })
    end, "View command history")
    map("<leader>w", MiniExtra.pickers.diagnostic, "View diagnostics")
    map("<leader>gc", MiniExtra.pickers.git_commits, "View commits")
    map("<leader>gC", function()
      MiniExtra.pickers.git_commits({ path = vim.api.nvim_buf_get_name(0) })
    end, "View current buffer commits")
    map("<leader>gb", MiniExtra.pickers.git_branches, "View git branches")
    map("<leader>gd", MiniExtra.pickers.git_hunks, "View git diff")
    map("<leader>h", MiniPick.builtin.help, "View help tags")
    map("<leader>j", function()
      MiniExtra.pickers.list({ scope = "jump" })
    end, "View jumplist")
    map("<leader>k", MiniExtra.pickers.keymaps, "View keymaps")
    map("<leader>/", MiniPick.builtin.grep_live, "Search for string")
    map("<leader>l", function()
      MiniExtra.pickers.list({ scope = "location" })
    end, "View location list")
    map("<leader>M", MiniExtra.pickers.manpages, "Open man pages")
    map("<leader>m", MiniExtra.pickers.marks, "View marks")
    map("<leader>q", function()
      MiniExtra.pickers.list({ scope = "quickfix" })
    end, "View quickfix list")
    map("<leader>r", MiniExtra.pickers.registers, "View registers")
    map("<leader>R", MiniPick.builtin.resume, "Resume last picker")
    map("<leader>sh", function()
      MiniExtra.pickers.history({ scope = "/" })
    end, "Open search history")

    local file_commands = {
      rg = { "rg", "--files", "--color=never" },
      fd = { "fd", "--type=f", "--color=never" },
      git = {
        "git",
        "--config",
        "core.quotepath=false",
        "ls-files",
        "--deduplicate",
        "--cached",
        "--others",
        "--exclude-standard",
      },
    }

    --- MiniPick.builtin.files(), but listing previously visited files first
    ---@param local_opts? { tool?: "rg"|"fd"|"git"|"fallback" }
    ---@param opts? table Options forwarded to MiniPick.start()
    local function visit_files(local_opts, opts)
      local tool = (local_opts or {}).tool
        or vim.iter({ "rg", "fd", "git" }):find(
          ---@param t string
          function(t)
            return vim.fn.executable(t) == 1
          end
        )
        or "fallback"
      assert(tool == "fallback" or file_commands[tool], "Wrong 'tool' for visit_files")

      opts = vim.tbl_deep_extend("force", {
        source = {
          name = string.format("Files (%s)", tool),
          show = MiniPick.config.source.show or function(buf_id, items, query)
            MiniPick.default_show(buf_id, items, query, { show_icons = true })
          end,
        },
      }, opts or {})

      local cwd = vim.fs.normalize(vim.fn.fnamemodify(opts.source.cwd or vim.fn.getcwd(), ":p"))
      local current = vim.fs.relpath(cwd, vim.api.nvim_buf_get_name(0))

      local visited = {}
      for _, path in ipairs(require("mini.visits").list_paths(cwd)) do
        local relative = vim.fs.relpath(cwd, path)
        if relative and vim.fn.filereadable(path) == 1 then
          table.insert(visited, relative)
        end
      end

      --- Visited files first and the current file last
      ---@param files string[]
      ---@return string[]
      local function saturate_visited(files)
        local items, seen = {}, {}
        for _, list in ipairs({ visited, files }) do
          for _, item in ipairs(list) do
            if item ~= "" and item ~= current and not seen[item] then
              seen[item] = true
              table.insert(items, item)
            end
          end
        end
        if vim.list_contains(files, current) then
          table.insert(items, current)
        end
        return items
      end

      if tool == "fallback" then
        opts.source.items = vim.schedule_wrap(function()
          local files = {}
          for path, path_type in vim.fs.dir(cwd, { depth = math.huge }) do
            if path_type == "file" then
              table.insert(files, path)
            end
          end
          MiniPick.set_picker_items(saturate_visited(files))
        end)
        return MiniPick.start(opts)
      end

      return MiniPick.builtin.cli(
        { command = file_commands[tool], postprocess = saturate_visited },
        opts
      )
    end

    map("<leader><leader>", visit_files, "Find files")
  end,
}
