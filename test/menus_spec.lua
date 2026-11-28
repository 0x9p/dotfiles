-- The <Space> menu as a whole, the keys that open a picker, a tool or another program, and the
-- keys of Neovim that are switched off.

local h = dofile("test/helpers.lua")
local child, eq = h.child, h.eq
local type_keys = child.type_keys

describe("Given a file on screen", function()
  before_each(function() h.given_files({ "a.lua" }) end)
  after_each(child.stop)

  it("then <Space> holds only the menus a, b, c, e, f, g, t, u, w", function()
    local menus = child.lua_get([[(function()
      local seen = {}
      for _, map in ipairs(vim.api.nvim_get_keymap("n")) do
        if map.lhs:sub(1, 1) == " " then seen[#map.lhs > 2 and map.lhs:sub(2, 2) or map.lhs] = true end
      end
      local letters = vim.tbl_keys(seen)
      table.sort(letters)
      return letters
    end)()]])
    eq(menus, { "a", "b", "c", "e", "f", "g", "t", "u", "w" })
  end)

  it("then every key under <Space> has a description for the popup", function()
    local missing = child.lua_get([[(function()
      local keys = {}
      for _, mode in ipairs({ "n", "x" }) do
        for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
          if map.lhs:sub(1, 1) == " " and (map.desc or "") == "" then keys[#keys + 1] = map.lhs end
        end
      end
      return keys
    end)()]])
    eq(missing, {})
  end)

  it("then README.md documents exactly the <Space> keys that exist", function()
    local mapped = child.lua_get([[(function()
      local keys = {}
      for _, mode in ipairs({ "n", "x" }) do
        for _, map in ipairs(vim.api.nvim_get_keymap(mode)) do
          if map.lhs:sub(1, 1) == " " then keys["<Space>" .. map.lhs:sub(2):gsub("<lt>", "<")] = true end
        end
      end
      return vim.tbl_keys(keys)
    end)()]])
    local readme = table.concat(vim.fn.readfile("README.md"), "\n")

    local documented_but_missing = {}
    for key in readme:gmatch("`%d*(<Space>[^`%s]+)`") do
      local exists = vim.iter(mapped):any(function(lhs) return vim.startswith(lhs, key) end)
      if not exists then documented_but_missing[key] = true end
    end
    eq(vim.tbl_keys(documented_but_missing), {})

    local existing_but_undocumented = vim.tbl_filter(function(lhs) return not readme:find("`" .. lhs .. "`", 1, true) end, mapped)
    eq(existing_but_undocumented, {})
  end)

  it("then code, buffers and utilities have no key directly under <Space>", function()
    local old = { "<Space>x", "<Space>X", "<Space>k", "<Space>r", "<Space>l", "<Space>s", "<Space>S", "<Space>d", "<Space>D", "<Space>=" }
    eq(h.mapped("n", old), {})
  end)

  -- These start another program or need a repository, so only the command behind the key is checked.
  it("then the keys for Claude Code, the database client, Markdown and diffs run their commands", function()
    local wanted = {
      ["<Space>aa"] = "<Cmd>ClaudeCode<CR>",
      ["<C-,>"] = "<Cmd>ClaudeCode<CR>",
      ["<Space>af"] = "<Cmd>ClaudeCodeFocus<CR>",
      ["<Space>ar"] = "<Cmd>ClaudeCode --resume<CR>",
      ["<Space>asf"] = "<Cmd>ClaudeCodeAdd %<CR>",
      ["<Space>ada"] = "<Cmd>ClaudeCodeDiffAccept<CR>",
      ["<Space>adr"] = "<Cmd>ClaudeCodeDiffDeny<CR>",
      ["<Space>ud"] = "<Cmd>DBUIToggle<CR>",
      ["<Space>usm"] = "<Cmd>RenderMarkdown toggle<CR>",
      ["<Space>gh"] = "<Cmd>DiffviewFileHistory %<CR>",
    }
    local found = {}
    for key in pairs(wanted) do
      found[key] = child.fn.maparg(key, "n")
    end
    eq(found, wanted)
    eq(child.fn.maparg("<Space>ass", "x"), "<Cmd>ClaudeCodeSend<CR>")
    local commands = {
      "ClaudeCode",
      "ClaudeCodeFocus",
      "ClaudeCodeAdd",
      "ClaudeCodeSend",
      "ClaudeCodeDiffAccept",
      "ClaudeCodeDiffDeny",
      "DBUIToggle",
      "RenderMarkdown",
      "DiffviewClose",
      "DiffviewFileHistory",
      "DiffviewOpen",
      "Neogit",
    }
    eq(vim.tbl_filter(function(name) return child.fn.exists(":" .. name) ~= 2 end, commands), {})
  end)

  it(
    "then copying and pasting use the system clipboard, and no <Space> key is needed for it",
    function() eq({ child.o.clipboard, h.mapped("n", { "<Space>y", "<Space>Y", "<Space>p", "<Space>P" }) }, { "unnamedplus", {} }) end
  )

  it("when Option-p is typed in the file finder, then the preview is hidden, and shown again after typing it again", function()
    local previews =
      "#vim.tbl_filter(function(win) return vim.bo[vim.api.nvim_win_get_buf(win)].filetype == 'snacks_picker_preview' or vim.w[win].snacks_picker_preview end, vim.api.nvim_list_wins())"
    local windows = "#vim.api.nvim_list_wins()"
    type_keys("<Space>ff")
    eq(h.picker_lists(3), true)
    local with_preview = child.lua_get(windows)
    type_keys("<M-p>")
    eq(h.wait(windows .. " < " .. with_preview), true)
    type_keys("<M-p>")
    eq(h.wait(windows .. " == " .. with_preview), true)
    local _ = previews
  end)

  it("when <Space>ff is typed, then the file finder opens", function()
    type_keys("<Space>ff")
    eq(h.picker(), "Files")
  end)

  it("when <Space>ft is typed, then the text search opens", function()
    type_keys("<Space>ft")
    eq(h.picker(), "Grep")
  end)

  it("when the cursor jumped to another file and <Space>fj is typed, then the jump list opens", function()
    child.cmd("edit .stylua.toml")
    type_keys("<Space>fj")
    eq({ h.picker(), h.picker_count(1) >= 1 }, { "Jumps", true })
  end)

  it("when <Space>fc is typed, then the list of commands opens", function()
    type_keys("<Space>fc")
    eq(h.picker(), "Commands")
  end)

  it("when <Space>fh is typed, then the list of help pages opens", function()
    type_keys("<Space>fh")
    eq(h.picker(), "Help")
  end)

  it("when the file finder was used and closed and <Space>fl is typed, then it opens again with the same query", function()
    type_keys("<Space>ff")
    eq(h.picker(), "Files")
    type_keys("stylua")
    eq(h.picker_lists(1), true)
    type_keys("<Esc>", "<Esc>")
    eq(h.wait("Snacks.picker.get()[1] == nil"), true)
    type_keys("<Space>fl")
    eq({ h.picker(), h.picker_lists(1) }, { "Files", true })
  end)

  it("when <Space> f f are typed slowly, through the popup, then the file finder opens", function()
    h.type_slowly("<Space>", "f", "f")
    eq(h.picker(), "Files")
  end)

  it("when <Space>et is typed, then the file tree opens, and closes after typing it again", function()
    type_keys("<Space>et")
    eq(h.filetype(), "NvimTree")
    type_keys("<Space>et")
    eq({ h.filetype(), h.windows() }, { "lua", 1 })
  end)

  it("when <Space>ed is typed, then the directory of the file opens as text", function()
    type_keys("<Space>ed")
    eq(h.wait("vim.bo.filetype == 'oil'"), true)
  end)

  it("when - is typed, then the directory of the file opens as text", function()
    type_keys("-")
    eq(h.wait("vim.bo.filetype == 'oil'"), true)
  end)

  it("when <Space>ut is typed, then a terminal opens, and Ctrl-/ hides it", function()
    type_keys("<Space>ut")
    eq(h.wait("vim.bo.buftype == 'terminal'"), true)
    type_keys("<C-/>")
    eq(h.wait("vim.bo.buftype == ''"), true)
  end)

  it("when <Space>ul is typed, then Mason opens", function()
    type_keys("<Space>ul")
    eq(h.wait("vim.bo.filetype == 'mason'"), true)
  end)

  it("when <Space>um is typed, then the notification history opens", function()
    type_keys("<Space>um")
    eq(h.wait("vim.bo.filetype == 'snacks_notif_history'"), true)
  end)

  it("when <Space>usf is typed, then format on save is off, and on again after typing it again", function()
    type_keys("<Space>usf")
    eq(child.g.format_on_save, false)
    type_keys("<Space>usf")
    eq(child.g.format_on_save, true)
  end)
end)

describe("Given the lines `local x = (foo)`, `local y = 2` and `local z = 3` with the cursor on x", function()
  local lines = { "local x = (foo)", "local y = 2", "local z = 3" }
  local selection = [[table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), "\n")]]
  --- Sorted list of the keys in a string of keys separated by spaces.
  local function sorted(keys)
    local list = vim.split(keys, " ")
    table.sort(list)
    return list
  end
  --- What a key must not have changed: the text, the cursor, the mode, the windows, the macro recording.
  local function state()
    return {
      child.api.nvim_buf_get_lines(0, 0, -1, false),
      { h.row(), h.column() },
      child.fn.mode(1),
      h.windows(),
      child.fn.reg_recording(),
      h.buffer(),
    }
  end
  local untouched = { lines, { 1, 7 }, "n", 1, "", "a.lua" }

  before_each(function()
    h.given_files({ ["a.lua"] = lines })
    h.cursor(1, 7)
  end)
  after_each(child.stop)

  it("when keys that Neovim has but this setup does not name are typed, then nothing happens", function()
    -- stylua: ignore
    local keys = {
      "x", "X", "J", "~", "G", "$", "^", "0", "K", "U", "Y", "&", "W", "E", "B", "H", "L", "M", "%",
      "{", "}", "(", ")", "#", "?", "|", "_", "+", "!", "=", "q", "@", '"', "'", "`", "t)", "T(",
      "ZZ", "ZQ", "zt", "zz", ">>", "<lt><lt>", "==", "[[", "]]", "<C-a>", "<C-x>", "<C-e>", "<C-y>",
      "<C-w>", "<C-^>", "<C-]>", "<C-t>", "<C-g>", "<C-z>",
    }
    for _, key in ipairs(keys) do
      type_keys(key)
    end
    eq(state(), untouched)
  end)

  it("when g or m is followed by a key that the menu does not have, then nothing happens", function()
    -- stylua: ignore
    for _, key in ipairs({ "gg", "gJ", "gU", "g~", "gv", "gi", "gq", "gx", "ga", "gd", "gf", "ge", "g;", "ma", "mm", "glx" }) do
      type_keys(key)
    end
    eq(state(), untouched)
  end)

  it("when z t are typed slowly, then no popup opens and nothing happens", function()
    h.type_slowly("z", "t")
    eq({ state(), h.floats() }, { untouched, {} })
  end)

  it("when the word is selected and keys that this setup does not name are typed, then the text and the selection stay", function()
    type_keys("s", "w")
    for _, key in ipairs({ "u", "U", "J", "~", "x", "X", "o", "O", ">", "<lt>", "=", "I", "A", "$", "G", "gg", "gu", "gJ", "<C-a>" }) do
      type_keys(key)
    end
    eq({ child.api.nvim_buf_get_lines(0, 0, -1, false), child.fn.mode(), child.lua_get(selection) }, { lines, "v", "x" })
  end)

  it("then in normal mode only the keys named in keymaps.lua do something", function()
    local kept = "h j k l w b e f F ; , / n N * i a I A o O d D p P v V <C-v> y u <C-r> . : <C-d> <C-u> <C-f> <C-b> <C-o>"
    local own = "s S c C r R - <C-h> <C-j> <C-k> <C-l> <C-c>"
    local menus = "g m <Space>"
    eq(h.working_keys("n"), sorted(kept .. " " .. own .. " " .. menus))
  end)

  it("then on a selection only the keys named in keymaps.lua and the objects of mini.ai do something", function()
    local kept = "h j k l w b e f F ; , / n N * d p v V <C-v> y : <C-d> <C-u> <C-f> <C-b>"
    local own = "s c r <C-c>"
    local plugins = "a i"
    local menus = "g m <Space>"
    eq(h.working_keys("x"), sorted(kept .. " " .. own .. " " .. plugins .. " " .. menus))
  end)

  it("then after a verb only the keys named in keymaps.lua and the objects of mini.ai do something", function()
    local kept = "h j k l b e f F ; , / n N * d y"
    local own = [[s c r w p ( [ { " ' `]]
    local plugins = "a i"
    local menus = "g"
    eq(h.working_keys("o"), sorted(kept .. " " .. own .. " " .. plugins .. " " .. menus))
  end)

  it("then README.md names every key of Neovim that is kept", function()
    local readme = table.concat(vim.fn.readfile("README.md"), "\n")
    local kept = "h j k l w b e f F ; , / n N * i a I A o O d D p P v V <C-v> y u <C-r> . : <C-d> <C-u> <C-f> <C-b> <C-o>"
    local missing = vim.tbl_filter(function(key)
      local written = key:gsub("^<C%-(.)>$", "Ctrl-%1")
      return not readme:find("`" .. written .. "`", 1, true)
    end, vim.split(kept, " "))
    eq(missing, {})
  end)

  it("when a help page is open and Ctrl-] is typed on a link, then the page it points to opens", function()
    child.cmd("help")
    child.fn.search("|quickref|")
    child.cmd("normal! l")
    type_keys("<C-]>")
    eq(h.buffer(), "quickref.txt")
  end)
end)
