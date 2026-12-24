-- Make sure that we actually have randomness in the config
math.randomseed(vim.uv.hrtime())

local lazy_path = vim.fs.joinpath(vim.fn.stdpath("data") --[[@as string]], "lazy", "lazy.nvim")

if not vim.uv.fs_stat(lazy_path) then
  vim
    .system({
      "git",
      "clone",
      "--filter=blob:none",
      "https://github.com/folke/lazy.nvim.git",
      "--branch=stable",
      lazy_path,
    })
    :wait()
end

vim.opt.runtimepath:prepend(lazy_path)

vim.opt.autoindent = true
vim.opt.autoread = true
vim.opt.backup = false
vim.opt.breakindent = true
vim.opt.cmdheight = 2
vim.opt.colorcolumn = { "80", "100", "120" }
vim.opt.completeopt:append({ "fuzzy", "noselect" })
vim.opt.confirm = true
vim.opt.cursorline = true
vim.opt.cursorlineopt = { "line" }
vim.opt.encoding = "UTF-8"
vim.opt.errorbells = false
vim.opt.expandtab = true
vim.opt.exrc = true
vim.opt.foldenable = false
vim.opt.hidden = true
vim.opt.hlsearch = true
vim.opt.inccommand = "nosplit"
vim.opt.incsearch = true
vim.opt.joinspaces = false
vim.opt.jumpoptions = { "view" }
vim.opt.laststatus = 3
vim.opt.linebreak = true
vim.opt.list = true
vim.opt.listchars = { space = "·", tab = "⭢ " }
vim.opt.magic = true
-- Remove progress messages from command line
vim.o.messagesopt = vim.o.messagesopt:gsub("progress:%w+", "progress:")
vim.opt.mouse = "nvi"
vim.opt.mousescroll = "ver:1,hor:6"
vim.opt.number = true
vim.opt.path:append("**")
vim.opt.relativenumber = true
vim.opt.ruler = true
vim.opt.scrolloff = 5
vim.opt.secure = true
vim.opt.shiftwidth = 0
vim.opt.shortmess:append("IcS")
vim.opt.showbreak = "+++ "
vim.opt.showcmd = true
vim.opt.showcmdloc = "last"
vim.opt.showmatch = true
vim.opt.showmode = false
vim.opt.sidescrolloff = 5
vim.opt.signcolumn = "yes"
vim.opt.smarttab = true
vim.opt.smartindent = true
vim.opt.softtabstop = 4
vim.opt.splitright = true
vim.opt.splitbelow = true
vim.opt.swapfile = false
vim.opt.tabclose = "uselast"
vim.opt.tabline = "%!v:lua.require('tristan957.tabline').render()"
vim.opt.tabstop = 4
vim.opt.undofile = true
vim.opt.updatetime = 250
vim.opt.wildmenu = true
vim.opt.winborder = "bold"
vim.opt.wrap = false
vim.opt.writebackup = false

vim.g.c_syntax_for_h = true
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.markdown_fenced_languages = {
  "ts=typescript", -- Because of Deno's language server
}
vim.g.omni_sql_no_default_maps = 1

--- Fuzzy finder implementation. One of "mini.pick" or "fzf-lua".
vim.g.picker = "mini.pick"

---@param name string
---@return string
---@nodiscard
local function runtimepath(name)
  return vim.fs.joinpath(vim.fn.stdpath("config") --[[@as string]], "runtimepaths", name)
end

local home = vim.uv.fs_realpath(vim.env.HOME) or vim.env.HOME

vim.g.project_settings_opts = {
  runtimepaths = {
    [vim.fs.joinpath(home, "Projects", "postgres")] = runtimepath("postgres"),
    [vim.fs.joinpath(home, "Projects", "postgresql")] = runtimepath("postgres"),
    [vim.fs.joinpath(home, "Projects", "tristan.partin.io")] = runtimepath("tristan.partin.io"),
  },
} --[[@as ProjectSettingsOpts]]

require("lazy").setup("plugins", {
  change_detection = {
    enabled = false,
    notify = false,
  },
  dev = {
    path = vim.fs.joinpath(vim.env.HOME, "Projects"),
  },
  diff = {
    cmd = "git",
  },
  install = {
    colorscheme = { "default" },
  },
  lockfile = vim.fs.joinpath(
    vim.env.HOME,
    "dotfiles",
    "modules",
    "home",
    "neovim",
    "lazy-lock.json"
  ),
  performance = {
    rtp = {
      -- lazy.nvim resets 'runtimepath', so add custom plugins here
      paths = {
        vim.fs.joinpath(
          vim.fn.stdpath("data") --[[@as string]],
          "site",
          "pack",
          "dotfiles",
          "opt",
          "review"
        ),
      },
      disabled_plugins = { "netrwPlugin", "rplugin", "tutor" },
    },
  },
  rocks = {
    enabled = false,
  },
  ui = {
    border = vim.o.winborder,
  },
})

vim.cmd.colorscheme("onedark_auto")

vim.api.nvim_create_autocmd("FileType", {
  desc = "User: fix backdrop for lazy window",
  pattern = "lazy_backdrop",
  group = vim.api.nvim_create_augroup("lazynvim-fix", { clear = true }),
  callback = function(ctx)
    local win = vim.fn.win_findbuf(ctx.buf)[1]
    vim.api.nvim_win_set_config(win, { border = "none" })
  end,
})

require("vim._core.ui2").enable({})

vim.cmd.packadd("cfilter")
vim.cmd.packadd("nvim.difftool")
vim.cmd.packadd("nvim.tohtml")
vim.cmd.packadd("nvim.undotree")

vim.keymap.set("c", "<C-r><C-b>", "<Plug>(review-insert-base)", { desc = "Insert the review base" })

require("tristan957")
