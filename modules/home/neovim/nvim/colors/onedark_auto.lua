-- Pick the onedarkpro.nvim variant that matches 'background'. Neovim reloads
-- the current color scheme whenever 'background' changes, so loading this one
-- is enough to follow light and dark mode.
local theme = vim.o.background == "light" and "onelight" or "onedark_vivid"

require("onedarkpro").load({ theme = theme })

-- Otherwise Neovim would reload the variant by name instead of this file
vim.g.colors_name = "onedark_auto"
