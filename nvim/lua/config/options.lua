-- Editor behaviour. Plain Neovim options only; see `:help '<option>'` for any of them.

local o = vim.o

-- Display
o.number = true
o.relativenumber = true
o.signcolumn = "yes" -- always reserve the git/diagnostic column so text does not shift
o.cursorline = true
o.wrap = false
o.scrolloff = 8
o.sidescrolloff = 8
o.list = true
o.listchars = "tab:» ,trail:·,nbsp:␣"
o.winborder = "rounded" -- border for every floating window (hover, pickers, ...)
o.showmode = false -- the statusline already shows the mode

-- Editing
o.expandtab = true
o.shiftwidth = 2
o.tabstop = 2
o.smartindent = true
o.undofile = true -- undo history survives closing the file
o.confirm = true -- ask instead of failing when quitting with unsaved changes

-- Search
o.ignorecase = true
o.smartcase = true
o.inccommand = "split" -- live preview of :substitute

-- Windows
o.splitright = true
o.splitbelow = true

-- Timing
o.updatetime = 250
o.timeoutlen = 300 -- how long a key sequence may pause; also the delay before the key hint popup

-- Copy, delete and paste use the system clipboard, so text moves freely between Neovim and
-- other programs.
o.clipboard = "unnamedplus"

vim.diagnostic.config({
  severity_sort = true,
  virtual_text = true, -- show the message at the end of the line
})
