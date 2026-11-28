-- Every key binding of this configuration is defined here and nowhere else.
--
-- Keys are organised the Helix way: press a prefix, and a popup lists what can follow.
--   <Space>       only menus:
--   <Space>f      find            <Space>e      files
--   <Space>b      buffers         <Space>w      windows         <Space>t      tabs
--   <Space>c      code            <Space>g      git             <Space>a      AI (Claude Code)
--   <Space>u      utilities
--   s c r d p     text: select, copy, replace, delete, paste
--   g             go to a place in the text or on the screen (gl: lines)
--   m             surround with brackets or quotes

local map = vim.keymap.set
local workspace = require("config.workspace")
local gitsigns = require("gitsigns")

--- Returns a function that opens the named Snacks picker (`:help snacks-picker-sources`).
local function pick(source)
  return function() Snacks.picker[source]() end
end

--- A menu that stays open, for actions that are repeated: stepping through a list, resizing.
--- `actions` maps a letter to a function. sticky(hint, actions)(letter) is the mapping for one
--- letter: it runs that action and then keeps reading keys, so that the other letters work
--- without the prefix. Esc closes the menu; any other key closes it and then does what it always
--- does. `hint` is shown in the bottom line while the menu is open.
local function sticky(hint, actions)
  return function(first)
    return function()
      local key = first
      while actions[key] do
        actions[key]()
        vim.api.nvim_echo({ { hint, "MoreMsg" } }, false, {})
        vim.cmd.redraw()
        local ok, typed = pcall(vim.fn.getcharstr)
        key = ok and typed or "\27"
      end
      vim.api.nvim_echo({ { "" } }, false, {})
      if key ~= "\27" then vim.api.nvim_feedkeys(key, "m", false) end
    end
  end
end

-- Group names shown in the popup.
require("which-key").add({
  { "<leader>f", group = "find" },
  { "<leader>e", group = "files" },
  { "<leader>b", group = "buffers" },
  { "<leader>w", group = "windows" },
  { "<leader>wg", group = "go to" },
  { "<leader>wm", group = "move" },
  { "<leader>ws", group = "split" },
  { "<leader>wr", group = "resize" },
  { "<leader>t", group = "tabs" },
  { "<leader>c", group = "code" },
  { "<leader>cg", group = "go to" },
  { "<leader>cs", group = "symbols" },
  { "<leader>ce", group = "errors" },
  { "<leader>g", group = "git" },
  { "<leader>gb", group = "blame" },
  { "<leader>gc", group = "changes" },
  { "<leader>a", group = "ai" },
  { "<leader>as", group = "send" },
  { "<leader>ad", group = "diff" },
  { "<leader>u", group = "utilities" },
  { "<leader>us", group = "switch" },
  { "gl", group = "line" },
  { "m", group = "surround" },
  -- Only meaningful right after the same verb (cc, rr), so not listed after other verbs.
  { "s", mode = "o", hidden = true },
  { "c", mode = "o", hidden = true },
  { "r", mode = "o", hidden = true },
})

-- <Space>f: find ----------------------------------------------------------------------------------
-- Lower case looks through the whole workspace, upper case only through the current file's
-- repository.

map("n", "<leader>ff", pick("files"), { desc = "File (workspace)" })
map("n", "<leader>fF", workspace.files, { desc = "File (current repository)" })
map("n", "<leader>ft", pick("grep"), { desc = "Text (workspace)" })
map("n", "<leader>fT", workspace.grep, { desc = "Text (current repository)" })
map({ "n", "x" }, "<leader>fw", pick("grep_word"), { desc = "Word under cursor / selection" })
map("n", "<leader>fj", pick("jumps"), { desc = "Place from the jump list" })
map("n", "<leader>fc", pick("commands"), { desc = "Command" })
map("n", "<leader>fh", pick("help"), { desc = "Help page" })
map("n", "<leader>fl", pick("resume"), { desc = "Last search again" })

-- <Space>e: files ---------------------------------------------------------------------------------

map("n", "<leader>et", "<cmd>NvimTreeToggle<cr>", { desc = "File tree" })
map("n", "<leader>ed", "<cmd>Oil<cr>", { desc = "Directory of the current file, as text" })
-- Shortcut for <Space>ed.
map("n", "-", "<cmd>Oil<cr>", { desc = "Directory of the current file, as text" })
-- In the tree and in every search window, Option-h shows / hides the files that .gitignore hides;
-- that key belongs to those windows and is set in plugins.lua.

-- <Space>b, <Space>w, <Space>t: buffers, windows, tabs --------------------------------------------
-- A buffer is an open file. A window is a pane that shows a buffer. A tab is a whole layout of windows.
--
-- Each has its own menu, and the same letter does the same thing in all three:
--                    buffer       window       tab
--   next             <Space>bn    <Space>wn    <Space>tn
--   previous         <Space>bp    <Space>wp    <Space>tp
--   last used        <Space>bb    <Space>ww    <Space>tt      (the menu key twice)
--   close            <Space>bc    <Space>wc    <Space>tc
--   close others     <Space>bo    <Space>wo    <Space>to
--   new              <Space>bN    <Space>wN    <Space>tN

--- Closes the current buffer and keeps the window layout. Special buffers (help, Neogit, terminal,
--- file tree, ...) have no file behind them, so their window is closed instead.
local function close_buffer()
  if vim.bo.buftype ~= "" and pcall(vim.cmd.close) then return end
  Snacks.bufdelete()
end

--- Buffers in the order they were last edited, most recent last. Used by <Space>bm.
local edited = {}
vim.api.nvim_create_autocmd({ "TextChanged", "TextChangedI" }, {
  callback = function(event)
    if vim.bo[event.buf].buftype ~= "" or edited[#edited] == event.buf then return end
    edited = vim.tbl_filter(function(buf) return buf ~= event.buf end, edited)
    edited[#edited + 1] = event.buf
  end,
})

--- Goes to the most recently edited file other than the current one.
local function last_modified_buffer()
  for i = #edited, 1, -1 do
    local buf = edited[i]
    if buf ~= vim.api.nvim_get_current_buf() and vim.api.nvim_buf_is_loaded(buf) then
      return vim.cmd.buffer(buf)
    end
  end
  vim.notify("No other file was modified in this session", vim.log.levels.WARN)
end

--- Runs a command; shows its error (e.g. "cannot close last tab page") as a short notification.
local function try(command)
  return function()
    local ok, err = pcall(vim.cmd, command)
    if not ok then vim.notify(tostring(err):gsub("^.-:E%d+: ", ""), vim.log.levels.WARN) end
  end
end

-- <Space>b: buffers.
map("n", "<leader>bn", "<cmd>bnext<cr>", { desc = "Next buffer" })
map("n", "<leader>bp", "<cmd>bprevious<cr>", { desc = "Previous buffer" })
map("n", "<leader>bb", try("buffer #"), { desc = "Last used buffer" })
map("n", "<leader>bc", close_buffer, { desc = "Close buffer" })
map("n", "<leader>bo", function() Snacks.bufdelete.other() end, { desc = "Close all other buffers" })
map("n", "<leader>bN", "<cmd>enew<cr>", { desc = "New empty buffer" })
map("n", "<leader>bl", pick("buffers"), { desc = "List buffers" })
map("n", "<leader>bm", last_modified_buffer, { desc = "Last modified buffer" })

-- <Space>w: windows. Three sub-menus share the letters t top, b bottom, l left, r right:
-- wg goes to the window on that side, wm moves this window to that side, ws splits it there.
map("n", "<leader>wn", "<C-w>w", { desc = "Next window" })
map("n", "<leader>wp", "<C-w>W", { desc = "Previous window" })
map("n", "<leader>ww", "<C-w>p", { desc = "Last used window" })
map("n", "<leader>wc", "<C-w>c", { desc = "Close window" })
map("n", "<leader>wo", "<C-w>o", { desc = "Close all other windows" })
map("n", "<leader>wN", "<cmd>vnew<cr>", { desc = "New window with an empty buffer" })
map("n", "<leader>wt", "<C-w>T", { desc = "Move window to a new tab" })

map("n", "<leader>wgt", "<C-w>k", { desc = "Go to the window above" })
map("n", "<leader>wgb", "<C-w>j", { desc = "Go to the window below" })
map("n", "<leader>wgl", "<C-w>h", { desc = "Go to the window on the left" })
map("n", "<leader>wgr", "<C-w>l", { desc = "Go to the window on the right" })
-- Shortcuts for the four keys above: the one window action that is used all the time.
map("n", "<C-k>", "<C-w>k", { desc = "Go to the window above" })
map("n", "<C-j>", "<C-w>j", { desc = "Go to the window below" })
map("n", "<C-h>", "<C-w>h", { desc = "Go to the window on the left" })
map("n", "<C-l>", "<C-w>l", { desc = "Go to the window on the right" })

map("n", "<leader>wmt", "<C-w>K", { desc = "Move window to the top" })
map("n", "<leader>wmb", "<C-w>J", { desc = "Move window to the bottom" })
map("n", "<leader>wml", "<C-w>H", { desc = "Move window to the far left" })
map("n", "<leader>wmr", "<C-w>L", { desc = "Move window to the far right" })

map("n", "<leader>wsr", "<C-w>v", { desc = "Split: new window on the right" })
map("n", "<leader>wsb", "<C-w>s", { desc = "Split: new window below" })

local resize = sticky("Resize:  w wider   n narrower   t taller   s shorter   Esc done", {
  w = function() vim.cmd("vertical resize +5") end,
  n = function() vim.cmd("vertical resize -5") end,
  t = function() vim.cmd("resize +3") end,
  s = function() vim.cmd("resize -3") end,
})
map("n", "<leader>wrw", resize("w"), { desc = "Wider" })
map("n", "<leader>wrn", resize("n"), { desc = "Narrower" })
map("n", "<leader>wrt", resize("t"), { desc = "Taller" })
map("n", "<leader>wrs", resize("s"), { desc = "Shorter" })
map("n", "<leader>wre", "<C-w>=", { desc = "Equal: all windows the same size" })
map("n", "<leader>wrf", function() Snacks.zen.zoom() end, { desc = "Full screen, and back" })

-- <Space>t: tabs.
map("n", "<leader>tn", try("tabnext"), { desc = "Next tab" })
map("n", "<leader>tp", try("tabprevious"), { desc = "Previous tab" })
map("n", "<leader>tt", try("tabnext #"), { desc = "Last used tab" })
map("n", "<leader>tc", try("tabclose"), { desc = "Close tab" })
map("n", "<leader>to", try("tabonly"), { desc = "Close all other tabs" })
map("n", "<leader>tN", try("tabnew"), { desc = "New tab" })

-- <Space>c: code ----------------------------------------------------------------------------------
-- Everything about code: the language server, formatting, commenting.

-- Neovim keeps its comment operator on gc / gcc. Those keys are removed with the rest of Neovim's
-- own keys (see "Every other key" at the end of this file); the action behind them is used here.
local comment_line = vim.fn.maparg("gcc", "n", false, true).callback
local comment_selection = vim.fn.maparg("gc", "x", false, true).callback

map("n", "<leader>cgd", pick("lsp_definitions"), { desc = "Definition" })
map("n", "<leader>cgD", pick("lsp_declarations"), { desc = "Declaration" })
map("n", "<leader>cgt", pick("lsp_type_definitions"), { desc = "Type definition" })
map("n", "<leader>cgi", pick("lsp_implementations"), { desc = "Implementation" })
map("n", "<leader>cgu", pick("lsp_references"), { desc = "Usages" })
map("n", "<leader>cd", vim.lsp.buf.hover, { desc = "Documentation for the symbol" })
map("n", "<leader>cr", vim.lsp.buf.rename, { desc = "Rename the symbol" })
map({ "n", "x" }, "<leader>ca", vim.lsp.buf.code_action, { desc = "Code action" })
map("n", "<leader>cl", vim.lsp.codelens.run, { desc = "Run code lens" })
map("n", "<leader>csf", pick("lsp_symbols"), { desc = "Symbols of the file" })
map("n", "<leader>csw", pick("lsp_workspace_symbols"), { desc = "Symbols of the workspace" })
map("n", "<leader>cef", pick("diagnostics_buffer"), { desc = "Errors and warnings of the file" })
map("n", "<leader>cew", pick("diagnostics"), { desc = "Errors and warnings of the workspace" })
local errors = sticky("Errors:  n next   p previous   Esc done", {
  n = function() vim.diagnostic.jump({ count = 1, float = true }) end,
  p = function() vim.diagnostic.jump({ count = -1, float = true }) end,
})
map("n", "<leader>cen", errors("n"), { desc = "Next error or warning" })
map("n", "<leader>cep", errors("p"), { desc = "Previous error or warning" })
map(
  { "n", "x" },
  "<leader>cf",
  function() require("conform").format({ lsp_format = "fallback" }) end,
  { desc = "Format file / selection" }
)
map("n", "<leader>cc", comment_line, { expr = true, desc = "Toggle comment" })
map("x", "<leader>cc", comment_selection, { expr = true, desc = "Toggle comment" })
-- Shortcut for <Space>cc. A count works: 3 Ctrl-c toggles three lines.
map("n", "<C-c>", comment_line, { expr = true, desc = "Toggle comment" })
map("x", "<C-c>", comment_selection, { expr = true, desc = "Toggle comment" })

-- <Space>g: git -----------------------------------------------------------------------------------
-- Everything here acts on the repository of the current file; see workspace.lua.

--- Opens the diff of all uncommitted changes, or closes the diff that is open.
local function toggle_diff()
  if require("diffview.lib").get_current_view() then return vim.cmd.DiffviewClose() end
  workspace.diffview()
end

map("n", "<leader>gs", workspace.neogit, { desc = "Status (Neogit)" })
map("n", "<leader>gr", workspace.repos, { desc = "Repositories of the workspace" })
map("n", "<leader>gl", workspace.log, { desc = "Log of commits" })
map("n", "<leader>gh", "<cmd>DiffviewFileHistory %<cr>", { desc = "History of the current file" })
map("n", "<leader>gd", toggle_diff, { desc = "Diff of uncommitted changes: open / close" })
map("n", "<leader>gz", workspace.lazygit, { desc = "Lazygit" })
map("n", "<leader>gbl", function() gitsigns.blame_line({ full = true }) end, { desc = "Blame the line" })
map("n", "<leader>gbf", gitsigns.blame, { desc = "Blame the file" })

-- <Space>gc: the changes in the current file. The menu stays open: n n s n u ...
local changes = sticky("Changes:  n next   p previous   s stage   u undo   v view   Esc done", {
  n = function() gitsigns.nav_hunk("next") end,
  p = function() gitsigns.nav_hunk("prev") end,
  s = gitsigns.stage_hunk,
  u = gitsigns.reset_hunk,
  v = gitsigns.preview_hunk,
})
map("n", "<leader>gcn", changes("n"), { desc = "Next change" })
map("n", "<leader>gcp", changes("p"), { desc = "Previous change" })
map("n", "<leader>gcs", changes("s"), { desc = "Stage / unstage the change" })
map("n", "<leader>gcu", changes("u"), { desc = "Undo the change" })
map("n", "<leader>gcv", changes("v"), { desc = "View the change" })
map("n", "<leader>gcl", workspace.changes, { desc = "List of changed files in all repositories" })
map(
  "x",
  "<leader>gcs",
  function() gitsigns.stage_hunk({ vim.fn.line("."), vim.fn.line("v") }) end,
  { desc = "Stage the selected lines" }
)
map(
  "x",
  "<leader>gcu",
  function() gitsigns.reset_hunk({ vim.fn.line("."), vim.fn.line("v") }) end,
  { desc = "Undo the selected lines" }
)

-- <Space>a: AI (Claude Code) ----------------------------------------------------------------------

map("n", "<leader>aa", "<cmd>ClaudeCode<cr>", { desc = "Show / hide Claude Code" })
-- Shortcut for <Space>aa. Also works while typing inside the Claude terminal, where <Space> is
-- just a space.
map({ "n", "t" }, "<C-,>", "<cmd>ClaudeCode<cr>", { desc = "Show / hide Claude Code" })
map("n", "<leader>af", "<cmd>ClaudeCodeFocus<cr>", { desc = "Focus Claude Code" })
map("n", "<leader>ar", "<cmd>ClaudeCode --resume<cr>", { desc = "Resume a conversation" })
map("n", "<leader>asf", "<cmd>ClaudeCodeAdd %<cr>", { desc = "Send the current file" })
map("x", "<leader>ass", "<cmd>ClaudeCodeSend<cr>", { desc = "Send the selection" })
map("n", "<leader>ada", "<cmd>ClaudeCodeDiffAccept<cr>", { desc = "Accept the proposed change" })
map("n", "<leader>adr", "<cmd>ClaudeCodeDiffDeny<cr>", { desc = "Reject the proposed change" })

-- <Space>u: utilities -----------------------------------------------------------------------------

map("n", "<leader>ut", function() Snacks.terminal() end, { desc = "Terminal" })
-- Shortcut for <Space>ut. Also works while typing inside the terminal.
map({ "n", "t" }, "<C-/>", function() Snacks.terminal() end, { desc = "Terminal" })
map("n", "<leader>ud", "<cmd>DBUIToggle<cr>", { desc = "Database client" })
map(
  "n",
  "<leader>um",
  function() Snacks.notifier.show_history() end,
  { desc = "Messages: notification history" }
)
map("n", "<leader>ul", "<cmd>Mason<cr>", { desc = "Language tools (Mason)" })
map("n", "<leader>uu", function() vim.pack.update() end, { desc = "Update plugins" })
map("n", "<leader>usf", function()
  vim.g.format_on_save = not vim.g.format_on_save
  vim.notify("Format on save: " .. (vim.g.format_on_save and "on" or "off"))
end, { desc = "Switch format on save" })
map("n", "<leader>usm", "<cmd>RenderMarkdown toggle<cr>", { desc = "Switch Markdown rendering" })

-- s c r d p: text ---------------------------------------------------------------------------------
-- A verb, then what it applies to: an object (w the word, ( inside the brackets, p the paragraph)
-- or a motion ($, e, ge, f + character). The verb twice is the whole line; the capital verb reaches
-- to the end of the line.
--
--   s select     c copy     r replace     d delete     p paste (P: before the cursor)
--
-- d and p are Neovim's own keys. Copy is what Neovim calls y (yank), replace is what it calls
-- c (change), select is v. Neovim's v, V and y keep working on purpose: plugin windows such as
-- Neogit and the file tree use s and c for their own actions, and text can still be selected
-- and copied there.

--- The operator behind s: selects what the motion or object after it covers. Being an operator,
--- s takes exactly the same motions and objects as c, r and d.
function _G.select_operator(kind)
  local visual = ({ char = "v", line = "V", block = "\22" })[kind]
  vim.cmd("normal! `[" .. visual .. "`]")
end

map("n", "s", function()
  vim.o.operatorfunc = "v:lua.select_operator"
  return "g@"
end, { expr = true, desc = "Select" })
map("n", "S", "vg_", { desc = "Select to the end of the line" })
map(
  "x",
  "s",
  function() return vim.fn.mode() == "V" and "" or "V" end,
  { expr = true, desc = "Extend to whole lines" }
)
map({ "n", "x" }, "c", "y", { desc = "Copy" })
map("n", "C", "y$", { desc = "Copy to the end of the line" })
map({ "n", "x" }, "r", "c", { desc = "Replace" })
map("n", "R", "C", { desc = "Replace to the end of the line" })

-- The verb twice. Neovim expects its own letter here (yy, cc), so the second letter is translated;
-- for s it becomes _, the motion that means "this line".
map("o", "s", function()
  local selecting = vim.v.operator == "g@" and vim.o.operatorfunc == "v:lua.select_operator"
  return selecting and "_" or "<Esc>"
end, { expr = true, desc = "Whole line" })
map(
  "o",
  "c",
  function() return vim.v.operator == "y" and "y" or "<Esc>" end,
  { expr = true, desc = "Whole line" }
)
map(
  "o",
  "r",
  function() return vim.v.operator == "c" and "c" or "<Esc>" end,
  { expr = true, desc = "Whole line" }
)

-- What a verb applies to is named by one key. Neovim wants an i ("inner") in front: iw, i(. Here
-- the key alone means that (the i form still works), and a + the key adds what surrounds it:
-- a( with the brackets, aw with the space. Each key replaces a motion that is rarely wanted after
-- a verb: w "up to the next word", ( { "sentence, paragraph", ' ` "up to a mark".
local objects = {
  { "w", "The word" },
  { "(", "Inside ( )" },
  { "[", "Inside [ ]" },
  { "{", "Inside { }" },
  { '"', 'Inside " "' },
  { "'", "Inside ' '" },
  { "`", "Inside ` `" },
}
for _, object in ipairs(objects) do
  map("o", object[1], "i" .. object[1], { remap = true, desc = object[2] })
end
-- dp is also Neovim's "put this change into the other file" while two files are compared.
map(
  "o",
  "p",
  function() return (vim.v.operator == "d" and vim.wo.diff) and "p" or "ip" end,
  { expr = true, remap = true, desc = "The paragraph" }
)

-- g: go to ----------------------------------------------------------------------------------------
-- Only moves the cursor or the screen. gl is the sub-menu for lines: the first and the last line
-- of the file, the begin, the end and the first character (after the indent) of this line. t and b scroll towards the top and the
-- bottom of the file: lower case half a page, upper case a whole page. c scrolls so that the line
-- of the cursor is in the centre of the screen.

map({ "n", "x", "o" }, "glf", "gg", { desc = "First line of the file" })
map({ "n", "x", "o" }, "gll", "G", { desc = "Last line of the file" })
map({ "n", "x", "o" }, "glb", "0", { desc = "Begin of the line" })
map({ "n", "o" }, "gle", "$", { desc = "End of the line" })
map("x", "gle", "g_", { desc = "End of the line" })
map({ "n", "x", "o" }, "gli", "^", { desc = "After the indent: first character of the line" })
map({ "n", "x" }, "gt", "<C-u>", { desc = "Half a page up" })
map({ "n", "x" }, "gc", "zz", { desc = "This line to the centre of the screen" })
map({ "n", "x" }, "gb", "<C-d>", { desc = "Half a page down" })
map({ "n", "x" }, "gT", "<C-b>", { desc = "A page up" })
map({ "n", "x" }, "gB", "<C-f>", { desc = "A page down" })
-- Neovim's bundled matchit plugin also matches words: if / else / end, <div> / </div>.
map("n", "gm", "<Plug>(MatchitNormalForward)", { desc = "Matching bracket" })
map("x", "gm", "<Plug>(MatchitVisualForward)", { desc = "Matching bracket" })
map("o", "gm", "<Plug>(MatchitOperationForward)", { desc = "Matching bracket" })
map("n", "g.", "`.", { desc = "Last modification" })
map(
  { "n", "x", "o" },
  "gw",
  function() MiniJump2d.start(MiniJump2d.builtin_opts.word_start) end,
  { desc = "Jump to a word by its label" }
)

-- m: surround -------------------------------------------------------------------------------------
-- ms add, md delete, mr replace the brackets or quotes around text. The keys are created by
-- mini.surround; see plugins.lua.

-- Other -------------------------------------------------------------------------------------------

map("n", "<Esc>", "<cmd>nohlsearch<cr>", { desc = "Clear search highlight" })

-- Every other key ---------------------------------------------------------------------------------
-- Neovim gives almost every key a meaning. Here a key works only when it is named: by a mapping
-- in this file, by a plugin, or in `kept` below, which leaves a key of Neovim as it is. Every
-- other letter, symbol and Ctrl combination does nothing, in normal mode and on a selection, and
-- cancels the verb when typed after one. The same holds after g and m: followed by a key that
-- the menu does not have, they do nothing.
--
-- To get a key of Neovim back, add it to `kept`.
--
-- Not touched: typing (insert mode, the command line, a terminal), the keys with their name
-- printed on them (arrows, Home, End, Page Up, Page Down, Enter, Tab, Backspace, Delete), the
-- mouse, and the windows of plugins, which define their keys for themselves.

-- n: normal mode. x: on a selection. o: after a verb.
local kept = {
  -- h j k l          left, down, up, right
  -- w b e            next word, previous word, end of the word
  -- f F ; ,          go to a character in the line, and repeat that
  -- / n N *          search, next / previous match, search the word under the cursor
  -- i a I A o O      start typing: before / after the cursor, at the begin / end of the line,
  --                  on a new line below / above
  -- d D p P          delete and paste (c, r and s are mappings, see "text" above)
  -- v V Ctrl-v y     Neovim's select and copy, for plugin windows where s and c are taken
  -- u Ctrl-r .       undo, redo, repeat the last change
  -- :                command line
  -- Ctrl-u Ctrl-d Ctrl-b Ctrl-f     shortcuts for gt gb gT gB: half a page / a page up and down
  -- Ctrl-o (and Ctrl-i, which is Tab to Neovim)     back / forward through the jump list
  n = "h j k l w b e f F ; , / n N * i a I A o O d D p P v V <C-v> y u <C-r> . : <C-d> <C-u> <C-f> <C-b> <C-o>",
  x = "h j k l w b e f F ; , / n N * d p v V <C-v> y : <C-d> <C-u> <C-f> <C-b>",
  -- After a verb: the keys that move the cursor (dj, cb, r/text), and d and y for dd and yy.
  o = "h j k l b e f F ; , / n N * d y",
}

-- Filetype plugins that come with Neovim add keys per language ([[ and ]] in many of them), and
-- the matchit plugin adds % and g%. This is the switch that Vim has for leaving all of them out.
vim.g.no_plugin_maps = true

-- Every key this applies to: the printable characters except the digits 1-9, which are counts,
-- and Ctrl with a letter or ] ^. Ctrl-i and Ctrl-m are left out: to Neovim they are Tab and Enter.
local every_key = { n = {}, x = {}, o = {} }
for byte = 32, 126 do
  local key = vim.fn.keytrans(string.char(byte))
  if not key:match("^[1-9]$") then
    for _, keys in pairs(every_key) do
      keys[#keys + 1] = key
    end
  end
end
for key in ("abcdefghjklnopqrstuvwxyz]^"):gmatch(".") do
  table.insert(every_key.n, "<C-" .. key .. ">")
  table.insert(every_key.x, "<C-" .. key .. ">")
end

--- What a switched-off key runs. A function and not Neovim's <Nop>: which-key lists <Nop> keys in
--- its popups, and opens a popup of its own for one that Neovim has longer commands for (z, [).
local function nothing() end

--- Removes Neovim's own mappings and switches off every key that has no mapping and is not kept.
local function switch_off_every_other_key()
  for _, old in ipairs(vim.g.inherited_mappings) do
    -- A plugin may have put its own action on the same key; that one stays.
    if vim.fn.maparg(old.lhs, old.mode, false, true).desc == old.desc then
      pcall(vim.keymap.del, old.mode, old.lhs)
    end
  end

  for mode, keys in pairs(every_key) do
    local keep = {}
    for key in kept[mode]:gmatch("%S+") do
      keep[vim.keycode(key)] = true
    end

    -- Every mapping that is typed as plain characters, and every beginning of one: g and gl of glf.
    local mapped, menus = {}, { [""] = true }
    for _, mapping in ipairs(vim.api.nvim_get_keymap(mode)) do
      -- Neovim stores a key such as Ctrl-h in two forms, for terminals that send it differently.
      for _, lhs in ipairs({ mapping.lhsraw, mapping.lhsrawalt }) do
        if not lhs:find("[\128-\255]") then
          mapped[lhs] = true
          for length = 1, #lhs - 1 do
            menus[lhs:sub(1, length)] = true
          end
        end
      end
    end

    -- Nothing in normal mode and on a selection. After a verb, Esc: it cancels the verb, where
    -- "nothing" would leave it waiting for the next key.
    local off = mode == "o" and "<Esc>" or nothing
    for menu in pairs(menus) do
      -- A key that is a mapping and also begins longer ones (a, then a( or an) is not a menu:
      -- its mapping reads what follows. The menus under <Space> are left out: Neovim has no
      -- commands there to switch off, and filling them takes thousands of mappings, which
      -- slows the start down.
      if not mapped[menu] and menu:sub(1, 1) ~= " " then
        for _, key in ipairs(keys) do
          local lhs = menu .. vim.keycode(key)
          local named = mapped[lhs] or menus[lhs] or (menu == "" and keep[lhs])
          -- The description hides the key from the popup.
          if not named then map(mode, lhs, off, { desc = "which_key_ignore" }) end
        end
      end
    end
  end
end
-- Plugins add their keys until the end of startup, so this runs after it.
vim.api.nvim_create_autocmd("VimEnter", { once = true, callback = switch_off_every_other_key })

-- A help page is a window of Neovim itself, and its links need a key.
vim.api.nvim_create_autocmd("FileType", {
  pattern = { "help", "man" },
  callback = function(event)
    map("n", "<C-]>", "<C-]>", { buffer = event.buf, desc = "Follow the link under the cursor" })
  end,
})
