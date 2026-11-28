-- Entry point. Each line loads one file from lua/config/, in this order.
-- README.md in the repository root explains what lives where and how to change it.

vim.g.mapleader = " "
vim.g.maplocalleader = ","

-- Neovim defines keys of its own before this file runs (`:help default-mappings`). They are noted
-- here, before a plugin adds or replaces one, so that keymaps.lua can tell them from the keys of
-- plugins and remove them.
local inherited = {}
for _, mode in ipairs({ "n", "x", "o" }) do
  for _, mapping in ipairs(vim.api.nvim_get_keymap(mode)) do
    inherited[#inherited + 1] = { mode = mode, lhs = mapping.lhs, desc = mapping.desc or "" }
  end
end
vim.g.inherited_mappings = inherited

require("config.options") -- editor behaviour, no plugins involved
require("config.plugins") -- the plugin list and each plugin's settings
require("config.languages") -- per-language tooling: parsers, LSP servers, formatters
require("config.keymaps") -- every key binding
