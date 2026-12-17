local group = vim.api.nvim_create_augroup("lsp", { clear = true })

vim.lsp.log.set_level("OFF")

-- Wait to enable language servers until the first real file is opened
vim.api.nvim_create_autocmd("FileType", {
  group = group,
  desc = "Enable LSP configs on the first real file",
  callback = function(ev)
    if vim.bo[ev.buf].buftype ~= "" then
      return
    end

    vim.lsp.enable({
      "ast_grep",
      "bashls",
      "biome",
      "blueprint_ls",
      "clangd",
      "cmake",
      "copilot",
      "cssls",
      "docker_language_server",
      -- "emmylua_ls",
      "fish_lsp",
      "gleam",
      "gopls",
      "harper_ls",
      "helm_ls",
      "html",
      "jqls",
      "jsonls",
      "jsonnet_ls",
      "just",
      "kcl",
      "lemminx",
      "lua_ls",
      "marksman",
      "muon",
      "nib",
      -- "nixd",
      "nushell",
      "postgres_lsp",
      -- "pyrefly",
      "ruff",
      "rust_analyzer",
      "stylua",
      "svelte",
      "systemd_lsp",
      "tombi",
      "terraformls",
      "tilt_ls",
      "tinymist",
      "tmux_ls",
      "tofu_ls",
      "tsc",
      "ts_query_ls",
      "ty",
      "vacuum",
      "vimls",
      "yamlls",
      "zls",
    })

    -- Delete this autocmd
    return true
  end,
})

vim.api.nvim_create_autocmd("LspProgress", {
  group = group,
  callback = function(ev)
    local value = ev.data.params.value
    vim.api.nvim_echo({ { value.message or "done" } }, false, {
      id = "lsp." .. ev.data.params.token,
      kind = "progress",
      source = "vim.lsp",
      title = value.title,
      status = value.kind ~= "end" and "running" or "success",
      percent = value.percentage,
    })
  end,
})

vim.api.nvim_create_autocmd("LspAttach", {
  group = group,
  callback = function(ev)
    local pickers = require("mini.extra").pickers

    local client = vim.lsp.get_client_by_id(ev.data.client_id)
    assert(client ~= nil)

    local map = function(mode, lhs, rhs, desc, opts)
      vim.keymap.set(
        mode,
        lhs,
        rhs,
        vim.tbl_extend("force", { buffer = ev.buf, desc = desc }, opts or {})
      )
    end

    map("n", "gd", function()
      pickers.lsp({ scope = "definition" })
    end, "Goto definitions")
    map("n", "gD", function()
      pickers.lsp({ scope = "declaration" })
    end, "Goto declarations")
    map("n", "g(", vim.lsp.buf.incoming_calls, "Show incoming calls")
    map("n", "g)", vim.lsp.buf.outgoing_calls, "Show outgoing calls")
    map("n", "grr", function()
      pickers.lsp({ scope = "references" })
    end, "Show references")
    map("n", "gra", vim.lsp.buf.code_action, "View code actions")
    -- map("n", "grt", function()
    --   pickers.lsp({ scope = "type_definition" })
    -- end, "Goto type definition")
    -- map("n", "grx", vim.lsp.codelens.run, "Run code lens")
    map("n", "gO", function()
      pickers.lsp({ scope = "document_symbol" })
    end, "Search document symbols")
    map("n", "go", function()
      pickers.lsp({ scope = "workspace_symbol_live" })
    end, "Search workspace symbols")

    -- Highlight references to the symbol under the cursor
    if client:supports_method("textDocument/documentHighlight", ev.buf) then
      local highlight_group =
        vim.api.nvim_create_augroup("lsp_highlight_" .. ev.buf, { clear = true })

      vim.api.nvim_create_autocmd({ "CursorHold", "CursorHoldI" }, {
        group = highlight_group,
        buf = ev.buf,
        callback = vim.lsp.buf.document_highlight,
      })
      vim.api.nvim_create_autocmd({ "CursorMoved", "CursorMovedI", "BufLeave" }, {
        group = highlight_group,
        buf = ev.buf,
        callback = vim.lsp.buf.clear_references,
      })
    end

    -- Enable codelens
    if client:supports_method("textDocument/codeLens", ev.buf) then
      vim.lsp.codelens.enable(true, { bufnr = ev.buf })
    end

    -- Enable completion
    -- if client:supports_method("textDocument/completion") then
    --  vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    -- end

    -- Enable document coloring
    if client:supports_method("textDocument/documentColor", ev.buf) then
      vim.lsp.document_color.enable(true, { bufnr = ev.buf })

      map("n", "<Leader>p", function()
        vim.lsp.document_color.color_presentation()
      end, "Select color presentation")
    end

    -- Enable inlay hints
    if client:supports_method("textDocument/inlayHint", ev.buf) then
      vim.lsp.inlay_hint.enable(true, { bufnr = ev.buf })
    end

    -- Enable inline completion
    if client:supports_method("textDocument/inlineCompletion", ev.buf) then
      vim.lsp.inline_completion.enable(true, { bufnr = ev.buf })

      map("i", "<C-.>", function()
        if not vim.lsp.inline_completion.get() then
          return vim.keycode("<C-.>")
        end
      end, "Accept inline completion", { expr = true })
      map("i", "<C-,>", vim.lsp.inline_completion.select, "Switch inline completion")
    end
  end,
})
