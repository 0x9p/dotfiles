-- The text keys: g go to, the verbs s c r d p with what they apply to, f find, m surround.

local h = dofile("test/helpers.lua")
local child, eq = h.child, h.eq
local type_keys = child.type_keys

describe("Given a file of 200 lines with the cursor on line 100 in the middle of the screen", function()
  local top, bottom

  before_each(function()
    h.given_files({ ["a.lua"] = h.long_file })
    h.cursor(100)
    type_keys("gc")
    top, bottom = child.fn.line("w0"), child.fn.line("w$")
  end)
  after_each(child.stop)

  it("when gll is typed, then the cursor is on the last line", function()
    type_keys("gll")
    eq(h.row(), 200)
  end)

  it("when glf is typed, then the cursor is on the first line", function()
    type_keys("glf")
    eq(h.row(), 1)
  end)

  it("when 42glf is typed, then the cursor is on line 42", function()
    type_keys("42glf")
    eq(h.row(), 42)
  end)

  it("when gg is typed, then nothing happens: glf is the one way to the first line", function()
    type_keys("gg")
    eq(h.row(), 100)
  end)

  it("when the line is selected and gll is typed, then the selection reaches the last line", function()
    type_keys("s", "s", "gll")
    eq({ child.fn.mode(), h.row() }, { "V", 200 })
  end)

  it("when dgll is typed, then everything from line 100 on is deleted", function()
    type_keys("d", "gll")
    eq(child.fn.line("$"), 99)
  end)

  it("when gli is typed, then the cursor is after the indent, on the first character of the line", function()
    type_keys("gle", "gli")
    eq(h.column(), 5)
  end)

  it("when gle is typed, then the cursor is on the last character of the line", function()
    type_keys("gle")
    eq(h.column(), #h.line())
  end)

  it("when glb is typed, then the cursor is in the first column", function()
    type_keys("gle", "glb")
    eq(h.column(), 1)
  end)

  it("when dgle is typed on the first non-blank character, then the rest of the line is deleted", function()
    type_keys("gli", "d", "gle")
    eq(h.line(), "    ")
  end)

  it("when g l f are typed slowly, through the popups, then the cursor is on the first line", function()
    h.type_slowly("g", "l", "f")
    eq(h.row(), 1)
  end)

  it("when gb and then gt are typed, then the text scrolls half a page down and back, and the cursor with it", function()
    local half = math.floor((bottom - top + 1) / 2)
    type_keys("gb")
    eq({ child.fn.line("w0"), h.row() }, { top + half, 100 + half })
    type_keys("gt")
    eq({ child.fn.line("w0"), h.row() }, { top, 100 })
  end)

  it("when gB is typed, then the text scrolls a page down: twice as far as with gb, and as far as with Ctrl-f", function()
    type_keys("gb")
    local half_page = child.fn.line("w0") - top
    type_keys("gt", "gB")
    local page = child.fn.line("w0") - top
    eq(page > half_page * 2 - 4, true)
    type_keys("gT")
    eq(child.fn.line("w0"), top)
    type_keys("<C-f>")
    eq(child.fn.line("w0") - top, page)
  end)

  it("when a line is selected and gb is typed, then the selection reaches half a page down", function()
    type_keys("s", "s", "gb")
    eq({ child.fn.mode(), h.row() }, { "V", 100 + math.floor((bottom - top + 1) / 2) })
  end)

  it("when g c are typed slowly on line 110, through the popup, then that line is in the centre of the screen", function()
    h.cursor(110)
    h.type_slowly("g", "c")
    eq({ h.row(), child.fn.line("w0"), child.fn.mode() }, { 110, top + 10, "n" })
  end)

  it("when g b are typed slowly, through the popup, then the text scrolls half a page down", function()
    h.type_slowly("g", "b")
    eq(child.fn.line("w0"), top + math.floor((bottom - top + 1) / 2))
  end)

  it("when line 70 was edited and g. is typed from the first line, then the cursor is on line 70", function()
    h.cursor(70)
    h.change_here()
    type_keys("glf")
    type_keys("g.")
    eq(h.row(), 70)
  end)

  it("when gw is typed, then the visible words get labels, and Enter jumps to the first of them", function()
    local labels = [[(function()
      local count = 0
      for name, id in pairs(vim.api.nvim_get_namespaces()) do
        if name:find("Jump2d") then count = count + #vim.api.nvim_buf_get_extmarks(0, id, 0, -1, {}) end
      end
      return count
    end)()]]
    type_keys("gw")
    eq(h.wait(labels .. " > 40"), true)
    type_keys("<CR>")
    eq({ h.row(), h.column(), child.lua_get(labels) }, { top, 5, 0 })
  end)

  it("when the cursor is on line 110 and gc is typed, then that line is in the centre of the screen", function()
    h.cursor(110)
    type_keys("gc")
    eq({ h.row(), child.fn.line("w0") }, { 110, top + 10 })
  end)

  it("when Ctrl-d and then Ctrl-u are typed, then the screen scrolls half a page down and back", function()
    type_keys("<C-d>")
    eq(child.fn.line("w0"), top + math.floor((bottom - top + 1) / 2))
    type_keys("<C-u>")
    eq(child.fn.line("w0"), top)
  end)

  it("when ma is typed, then no mark is set: m is only for surrounding", function()
    type_keys("ma")
    eq(child.fn.line("'a"), 0)
  end)

  it("when m z are typed slowly, through the popup, then no mark is set either", function()
    h.type_slowly("m", "z")
    eq(child.fn.line("'z"), 0)
  end)

  it(
    "then g holds no key for code or buffers, and the keys moved into gl are gone",
    function()
      eq(
        h.mapped("n", {
          "gd",
          "gD",
          "gy",
          "gr",
          "gi",
          "grn",
          "gra",
          "grr",
          "gri",
          "grt",
          "grx",
          "gcc",
          "ga",
          "gn",
          "gp",
          "ge",
          "gh",
          "gl",
          "gs",
          "gC",
          "g[",
          "g]",
          "zj",
          "zk",
          "mm",
          "]d",
          "[d",
          "]g",
          "[g",
        }),
        {}
      )
    end
  )
end)

describe("Given the lines `local x = (foo)` and `local y = 2` with the cursor on x", function()
  local selection = [[table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), "\n")]]
  local copied = function() return child.fn.getreg('"') end

  before_each(function()
    h.given_files({ ["a.lua"] = { "local x = (foo)", "local y = 2" } })
    type_keys("glb", "fx")
  end)
  after_each(child.stop)

  -- s: select
  it("when sw is typed, then the word is selected", function()
    type_keys("s", "w")
    eq({ child.fn.mode(), child.lua_get(selection) }, { "v", "x" })
  end)

  it("when s( is typed, then the text inside the brackets is selected", function()
    type_keys("s", "(")
    eq(child.lua_get(selection), "foo")
  end)

  it("when ss is typed, then the whole line is selected", function()
    type_keys("s", "s")
    eq({ child.fn.mode(), child.lua_get(selection) }, { "V", "local x = (foo)" })
  end)

  it("when ss and j are typed, then two whole lines are selected", function()
    type_keys("s", "s", "j")
    eq(child.lua_get(selection), "local x = (foo)\nlocal y = 2")
  end)

  it("when S is typed, then everything up to the end of the line is selected", function()
    type_keys("S")
    eq(child.lua_get(selection), "x = (foo)")
  end)

  it("when s w are typed slowly, through the popup, then the word is selected", function()
    h.type_slowly("s", "w")
    eq(child.lua_get(selection), "x")
  end)

  it("when the word is selected with sw and s is typed, then the selection grows to the whole line", function()
    type_keys("s", "w", "s")
    eq({ child.fn.mode(), child.lua_get(selection) }, { "V", "local x = (foo)" })
  end)

  it("when the word is selected with sw and d is typed, then the word is deleted", function()
    type_keys("s", "w", "d")
    eq(h.line(), "local  = (foo)")
  end)

  -- c: copy
  it("when cw is typed, then the word is copied and the text is unchanged", function()
    type_keys("c", "w")
    eq({ copied(), h.line(), child.fn.mode() }, { "x", "local x = (foo)", "n" })
  end)

  it("when cc is typed, then the line is copied", function()
    type_keys("c", "c")
    eq({ copied(), h.line() }, { "local x = (foo)\n", "local x = (foo)" })
  end)

  it("when 2cc is typed, then two lines are copied", function()
    type_keys("2", "c", "c")
    eq(copied(), "local x = (foo)\nlocal y = 2\n")
  end)

  it("when C is typed, then everything up to the end of the line is copied", function()
    type_keys("C")
    eq(copied(), "x = (foo)")
  end)

  it("when the brackets are selected with sa( and c is typed, then they are copied and the selection ends", function()
    type_keys("s", "a(", "c")
    eq({ copied(), child.fn.mode() }, { "(foo)", "n" })
  end)

  it("when c c are typed slowly, through the popup, then the line is copied", function()
    h.type_slowly("c", "c")
    eq(copied(), "local x = (foo)\n")
  end)

  it("when c ( are typed slowly, through the popup, then the text inside the brackets is copied", function()
    type_keys("ff")
    h.type_slowly("c", "(")
    eq(copied(), "foo")
  end)

  it("when cw is typed, then the word is in the system clipboard", function()
    type_keys("c", "w")
    eq(child.fn.getreg("+"), "x")
  end)

  it("when another program has copied text and p is typed, then that text is pasted", function()
    child.fn.setreg("+", "OUTSIDE")
    type_keys("p")
    eq(h.line(), "local xOUTSIDE = (foo)")
  end)

  -- p: paste
  it("when the line is copied with cc and p is typed, then the copy is below it", function()
    type_keys("c", "c", "p")
    eq({ h.line(1), h.line(2), h.line(3) }, { "local x = (foo)", "local x = (foo)", "local y = 2" })
  end)

  it("when foo is copied, x selected and p typed, then x is replaced by foo", function()
    type_keys("ff", "c", "w", "glb", "fx", "s", "w", "p")
    eq(h.line(), "local foo = (foo)")
  end)

  -- r: replace
  it("when rw is typed followed by a new word, then the word is replaced", function()
    type_keys("r", "w", "name", "<Esc>")
    eq(h.line(), "local name = (foo)")
  end)

  it("when rr is typed followed by new text, then the line is replaced", function()
    type_keys("r", "r", "return", "<Esc>")
    eq({ h.line(1), h.line(2) }, { "return", "local y = 2" })
  end)

  it("when R is typed followed by new text, then everything up to the end of the line is replaced", function()
    type_keys("R", "z = 1", "<Esc>")
    eq(h.line(), "local z = 1")
  end)

  it("when foo is selected with s( and r is typed followed by new text, then the selection is replaced", function()
    type_keys("s", "(", "r", "bar", "<Esc>")
    eq(h.line(), "local x = (bar)")
  end)

  it("when r r are typed slowly, through the popup, and new text follows, then the line is replaced", function()
    h.type_slowly("r", "r")
    type_keys("return", "<Esc>")
    eq(h.line(1), "return")
  end)

  it("when a word was replaced and . is typed on another word, then that word is replaced the same way", function()
    type_keys("r", "w", "name", "<Esc>", "j", "glb", "fy", ".")
    eq(h.line(2), "local name = 2")
  end)

  -- d: delete
  it("when dw is typed, then the word is deleted", function()
    type_keys("d", "w")
    eq(h.line(), "local  = (foo)")
  end)

  it("when dd is typed, then the line is deleted", function()
    type_keys("d", "d")
    eq({ child.fn.line("$"), h.line(1) }, { 1, "local y = 2" })
  end)

  it("when dc or dr is typed, then nothing is deleted", function()
    type_keys("d", "c")
    type_keys("d", "r")
    eq({ child.fn.line("$"), h.line(1), child.fn.mode() }, { 2, "local x = (foo)", "n" })
  end)

  it("when db is typed, then a key that moves the cursor works after a verb: the text back to the start of the word before is deleted", function()
    type_keys("d", "b")
    eq(h.line(1), "x = (foo)")
  end)

  it("when d} or d$ is typed, then nothing is deleted: those keys of Neovim are switched off", function()
    type_keys("d", "}")
    type_keys("d", "$")
    eq({ child.fn.line("$"), h.line(1), child.fn.mode() }, { 2, "local x = (foo)", "n" })
  end)

  -- f: find
  it("when fo is typed from the start of the line, then the cursor is on the first o, and ; goes on to the next one", function()
    type_keys("glb", "fo")
    eq(h.column(), 2)
    type_keys(";")
    eq(h.column(), 13)
  end)

  -- Neovim's own keys stay for plugin windows, where s and c mean something else.
  it("when viw and y are typed, then the word is selected and copied as in plain Neovim", function()
    type_keys("v", "iw")
    eq(child.lua_get(selection), "x")
    type_keys("y")
    eq(copied(), "x")
  end)
end)

-- The table of README.md "Select, copy, replace, delete, paste": every row, with each of the four verbs.
describe("Given a file with a word, brackets, quotes, a function call and a paragraph", function()
  local text = {
    [[local value = call("text", other)]],
    [[local list = { 1, 2 }]],
    [[local name = items[1] .. 'x']],
    "local raw = `a b`",
    "",
    "return value",
  }
  local paragraph = table.concat({ text[1], text[2], text[3], text[4] }, "\n")
  -- what, the keys after the verb, cursor line and column, the text it covers, whole lines?
  local rows = {
    { "the word", "w", 1, 7, "value" },
    { "the word and the space after it", "aw", 1, 7, "value " },
    { "the line", "twice", 1, 7, text[1], true },
    { "the rest of the line", "capital", 1, 7, [[value = call("text", other)]] },
    { "the text inside ( )", "(", 1, 22, [["text", other]] },
    { "the ( ) and the text inside", "a(", 1, 22, [[("text", other)]] },
    { "the text inside [ ]", "[", 3, 20, "1" },
    { "the text inside { }", "{", 2, 16, "1, 2" },
    { 'the text inside " "', '"', 1, 22, "text" },
    { 'the " " and the text inside', 'a"', 1, 22, [["text"]] },
    { "the text inside ' '", "'", 3, 27, "x" },
    { "the text inside ` `", "`", 4, 14, "a b" },
    { "the paragraph", "p", 2, 8, paragraph, true },
    { "three lines", "3twice", 1, 7, table.concat({ text[1], text[2], text[3] }, "\n"), true },
    { "the arguments of the function call", "if", 1, 22, [["text", other]] },
    { "the function call", "af", 1, 22, [[call("text", other)]] },
    { "the argument", "ia", 1, 28, "other" },
    { "the word, with the i of plain Neovim", "iw", 1, 7, "value" },
    { "everything up to the end of the word", "e", 1, 7, "value" },
    { "everything up to the last line of the file", "gll", 3, 1, table.concat({ text[3], text[4], text[5], text[6] }, "\n"), true },
    { "everything up to the next )", "f)", 1, 7, [[value = call("text", other)]] },
  }
  local selection = [[table.concat(vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), { type = vim.fn.mode() }), "\n")]]

  before_each(function() h.given_files({ ["a.lua"] = text }) end)
  after_each(child.stop)

  for _, row in ipairs(rows) do
    local what, object, line, column, covered, whole_lines = unpack(row)
    local function keys(verb)
      if object == "twice" then return { verb, verb } end
      if object == "3twice" then return { "3", verb, verb } end
      if object == "capital" then return { verb:upper() } end
      return { verb, object }
    end
    local function label(verb) return table.concat(keys(verb)) end
    local in_register = covered .. (whole_lines and "\n" or "")

    it(
      ("when the cursor is in %s, then %s selects, %s copies, %s replaces and %s deletes it"):format(
        what,
        label("s"),
        label("c"),
        label("r"),
        label("d")
      ),
      function()
        local function fresh()
          child.ensure_normal_mode()
          child.api.nvim_buf_set_lines(0, 0, -1, true, text)
          child.fn.cursor(line, column)
          child.fn.setreg('"', "")
        end

        fresh()
        type_keys(keys("s"))
        eq(child.lua_get(selection), covered)

        fresh()
        type_keys(keys("c"))
        eq({ child.fn.getreg('"'), child.api.nvim_buf_get_lines(0, 0, -1, true) }, { in_register, text })

        fresh()
        type_keys(keys("d"))
        eq(child.fn.getreg('"'), in_register)
        eq(#table.concat(child.api.nvim_buf_get_lines(0, 0, -1, true), "\n"), #table.concat(text, "\n") - #in_register)

        fresh()
        type_keys(keys("r"))
        eq(child.fn.mode(), "i")
        type_keys("NEW", "<Esc>")
        eq(child.fn.getreg('"'), in_register)
        eq(table.concat(child.api.nvim_buf_get_lines(0, 0, -1, true), "\n"):find("NEW", 1, true) ~= nil, true)
      end
    )
  end
end)

describe("Given two files that are compared side by side, with the cursor on a line that differs", function()
  before_each(function()
    h.given_files({ ["a.lua"] = { "same", "from a" }, ["b.lua"] = { "same", "from b" } })
    child.cmd("diffsplit b.lua")
    h.cursor(2)
  end)
  after_each(child.stop)

  it("when dp is typed, then the line is put into the other file, as in plain Neovim", function()
    type_keys("d", "p")
    child.cmd("wincmd p")
    eq({ h.buffer(), h.line(2) }, { "a.lua", "from b" })
  end)
end)

describe("Given the line `local x = (foo)` with the cursor on x", function()
  before_each(function()
    h.given_files({ ["a.lua"] = { "local x = (foo)" } })
    type_keys("glb", "fx")
  end)
  after_each(child.stop)

  it('when msw" is typed, then the word is in quotes', function()
    type_keys("ms", "w", '"')
    eq(h.line(), 'local "x" = (foo)')
  end)

  it("when the word is in quotes and mr\"' is typed, then the quotes are single", function()
    type_keys("ms", "iw", '"')
    type_keys("mr", '"', "'")
    eq(h.line(), "local 'x' = (foo)")
  end)

  it('when the word is in quotes and md" is typed, then the quotes are gone', function()
    type_keys("ms", "iw", '"')
    type_keys("md", '"')
    eq(h.line(), "local x = (foo)")
  end)

  it("when ms(] is typed inside the brackets, then the text inside them is in square brackets as well", function()
    type_keys("ff", "ms", "(", "]")
    eq(h.line(), "local x = ([foo])")
  end)

  it("when foo is selected and ms[ is typed, then the selection is in brackets", function()
    type_keys("ff", "viw", "ms", "[")
    eq(h.line(), "local x = ([ foo ])")
  end)

  it("when the cursor is on ( and gm is typed, then it is on the matching ), and back after typing it again", function()
    type_keys("f(")
    local open = h.column()
    type_keys("gm")
    eq(h.column(), open + 4)
    type_keys("gm")
    eq(h.column(), open)
  end)
end)
