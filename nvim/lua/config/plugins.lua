-- The plugin list and each plugin's settings.
--
-- Plugins are managed by vim.pack, the manager built into Neovim (`:help vim.pack`):
--   add     put a line in the list below and restart Neovim
--   update  :lua vim.pack.update()    review the changes, then :write to apply them
--   remove  delete the line, restart, then :lua vim.pack.del({ "plugin-name" })
-- Exact versions are recorded in nvim-pack-lock.json next to init.lua. Commit that file.

local function gh(repo) return "https://github.com/" .. repo end

vim.pack.add({
  -- Look
  { src = gh("catppuccin/nvim"), name = "catppuccin" }, -- colour scheme, same palette as Ghostty
  gh("nvim-mini/mini.nvim"), -- icons, statusline, auto-pairs, surround, text objects, label jumps
  gh("folke/which-key.nvim"), -- popup that lists the keys available after a prefix

  -- Navigation
  gh("folke/snacks.nvim"), -- pickers, terminal, notifications
  gh("nvim-tree/nvim-tree.lua"), -- file tree sidebar with git status per repository
  gh("stevearc/oil.nvim"), -- edit a directory like a text buffer

  -- Git
  gh("lewis6991/gitsigns.nvim"), -- change markers, hunk actions, blame
  gh("NeogitOrg/neogit"), -- status / stage / commit / rebase interface
  gh("sindrets/diffview.nvim"), -- side-by-side diffs and file history

  -- Languages (configured in languages.lua)
  gh("nvim-treesitter/nvim-treesitter"), -- installs syntax parsers
  gh("neovim/nvim-lspconfig"), -- ready-made settings for language servers
  gh("mason-org/mason.nvim"), -- installs language servers and formatters
  gh("WhoIsSethDaniel/mason-tool-installer.nvim"), -- keeps the Mason tool list installed
  gh("b0o/SchemaStore.nvim"), -- JSON/YAML schemas (GitHub Actions, compose, package.json, ...)
  { src = gh("saghen/blink.cmp"), version = vim.version.range("1.x") }, -- completion menu
  gh("stevearc/conform.nvim"), -- formatting

  -- Tools
  gh("coder/claudecode.nvim"), -- Claude Code in a split, aware of the current file and selection
  gh("tpope/vim-dadbod"), -- database client
  gh("kristijanhusak/vim-dadbod-ui"), -- database client interface
  gh("kristijanhusak/vim-dadbod-completion"), -- SQL completion from the connected database
  gh("MeanderingProgrammer/render-markdown.nvim"), -- renders Markdown inside the buffer
}, { confirm = false }) -- the list above is the confirmation; install missing plugins without asking

-- Look -------------------------------------------------------------------------------------------

require("catppuccin").setup({ flavour = "mocha" })
vim.cmd.colorscheme("catppuccin")

require("mini.icons").setup()
MiniIcons.mock_nvim_web_devicons() -- lets plugins that ask for nvim-web-devicons use mini.icons
require("mini.statusline").setup()
require("mini.pairs").setup() -- closes brackets and quotes
-- More text objects: a/i + f (call), a (argument), q (quote), b (bracket). mini.ai would also put
-- g[ and g] ("go to the edge of the object") into the g menu, which holds only the keys of keymaps.lua.
require("mini.ai").setup({ mappings = { goto_left = "", goto_right = "" } })
require("mini.surround").setup({
  -- The keys of Helix: ms<motion><char> add, md<char> delete, mr<old><new> replace.
  -- The other actions are switched off: m holds these three keys and nothing else.
  mappings = {
    add = "ms",
    delete = "md",
    replace = "mr",
    find = "",
    find_left = "",
    highlight = "",
    update_n_lines = "",
    suffix_last = "",
    suffix_next = "",
  },
})
require("mini.jump2d").setup({
  mappings = { start_jumping = "" }, -- bound to gw in keymaps.lua
  view = { dim = true, n_steps_ahead = 1 },
})

require("which-key").setup({
  -- The hints are a compact box in the bottom right corner, one key per line, where which-key by
  -- itself draws a bar across the bottom of the screen.
  win = {
    width = { min = 30, max = 60 },
    height = { min = 4, max = 0.75 },
    padding = { 0, 1 },
    col = -1,
    row = -1,
    border = "rounded",
    title = true,
    title_pos = "left",
  },
  layout = { width = { min = 30 } },
  -- which-key opens by itself after every prefix except a single lower-case letter; m is one.
  triggers = { { "<auto>", mode = "nxso" }, { "m", mode = { "n", "x" } } },
  -- which-key can also open for Neovim's own keys behind z, g, Ctrl-w, [ and ], and for marks,
  -- registers and spelling. Those keys are switched off (keymaps.lua, "Every other key").
  plugins = {
    marks = false,
    registers = false,
    spelling = { enabled = false },
    presets = { z = false, g = false, windows = false, nav = false },
  },
})

-- Navigation -------------------------------------------------------------------------------------

require("snacks").setup({
  picker = {
    sources = {
      -- Dotfiles (.github, .env, ...) are part of the project; .git itself stays excluded.
      files = { hidden = true },
      grep = { hidden = true },
    },
    -- Option-h shows / hides the files that .gitignore hides, here and in the file tree. Snacks
    -- has this on Option-i, and on Option-h a switch for dotfiles, which are always shown here.
    win = {
      input = { keys = { ["<a-h>"] = { "toggle_ignored", mode = { "i", "n" } }, ["<a-i>"] = false } },
      list = { keys = { ["<a-h>"] = "toggle_ignored", ["<a-i>"] = false } },
    },
  },
  input = {}, -- nicer prompt for rename and other single-line inputs
  notifier = {}, -- notifications in the corner instead of the message line
  bigfile = {}, -- switches off expensive features in very large files
})

-- nvim-tree looks up the git repository of every directory it opens, so each repository of a
-- multi-repository workspace gets its own status markers. (The Snacks file tree only asks the
-- tree's root directory, which shows nothing when the root is not itself a repository.)
require("nvim-tree").setup({
  hijack_netrw = false, -- oil opens directories instead
  hijack_directories = { enable = false },
  update_focused_file = { enable = true }, -- keep the file being edited selected in the tree
  git = { timeout = 2000 }, -- the default 400 ms switches git status off in large repositories
  view = { width = 36 },
  -- The tree's own keys (g? lists them), with one change: the switch for ignored files is on
  -- Option-h, as in every search window, instead of I.
  on_attach = function(buffer)
    local api = require("nvim-tree.api")
    api.config.mappings.default_on_attach(buffer)
    vim.keymap.del("n", "I", { buffer = buffer })
    vim.keymap.set(
      "n",
      "<M-h>",
      api.filter.git.ignored.toggle,
      { buffer = buffer, desc = "Show / hide ignored files" }
    )
  end,
})

require("oil").setup({
  view_options = { show_hidden = true },
})

-- Git --------------------------------------------------------------------------------------------

require("gitsigns").setup()
require("neogit").setup({
  integrations = { diffview = true, snacks = true },
})

-- Tools ------------------------------------------------------------------------------------------

require("claudecode").setup({})

vim.g.db_ui_use_nerd_fonts = 1
-- Saved connections and queries stay outside the repository because they can contain credentials.
vim.g.db_ui_save_location = vim.fn.stdpath("data") .. "/db_ui"

require("render-markdown").setup({})
