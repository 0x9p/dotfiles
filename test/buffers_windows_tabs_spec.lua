-- <Space>b buffers, <Space>w windows, <Space>t tabs: the same letter does the same thing in all three.

local h = dofile("test/helpers.lua")
local child, eq = h.child, h.eq
local type_keys = child.type_keys

describe("Given three open files a, b, c with a on screen", function()
  before_each(function() h.given_files({ "a.lua", "b.lua", "c.lua" }) end)
  after_each(child.stop)

  it("when <Space>bn is typed, then b is on screen", function()
    type_keys("<Space>bn")
    eq(h.buffer(), "b.lua")
  end)

  it("when <Space>bn is typed three times, then it has wrapped around to a", function()
    type_keys("<Space>bn", "<Space>bn", "<Space>bn")
    eq(h.buffer(), "a.lua")
  end)

  it("when <Space>bp is typed, then c is on screen", function()
    type_keys("<Space>bp")
    eq(h.buffer(), "c.lua")
  end)

  it("when b was left for c and <Space>bb is typed, then b is back, and c after typing it again", function()
    type_keys("<Space>bn", "<Space>bn")
    type_keys("<Space>bb")
    eq(h.buffer(), "b.lua")
    type_keys("<Space>bb")
    eq(h.buffer(), "c.lua")
  end)

  it("when b was edited and <Space>bm is typed from c, then b is on screen", function()
    type_keys("<Space>bn")
    h.change_here()
    type_keys("<Space>bn")
    type_keys("<Space>bm")
    eq(h.buffer(), "b.lua")
  end)

  it("when nothing was edited and <Space>bm is typed, then a stays on screen", function()
    type_keys("<Space>bm")
    eq(h.buffer(), "a.lua")
  end)

  it("when <Space>bl is typed, then the list of buffers opens", function()
    type_keys("<Space>bl")
    eq(h.picker(), "Buffers")
  end)

  it("when <Space> b n are typed slowly, through the popup, then b is on screen", function()
    h.type_slowly("<Space>", "b", "n")
    eq(h.buffer(), "b.lua")
  end)

  it("when <Space>bc is typed, then a is closed and b and c remain", function()
    type_keys("<Space>bc")
    eq(h.buffers(), { "b.lua", "c.lua" })
  end)

  it("when the window is split and <Space>bc is typed, then both windows stay open", function()
    type_keys("<Space>wsr", "<Space>bc")
    eq({ h.buffers(), h.windows() }, { { "b.lua", "c.lua" }, 2 })
  end)

  it("when <Space>bo is typed, then only a remains", function()
    type_keys("<Space>bn", "<Space>bp") -- b has been shown, so it is loaded as well
    type_keys("<Space>bo")
    eq(h.buffers(), { "a.lua" })
  end)

  it("when <Space>bN is typed, then an empty buffer is on screen and the three files stay open", function()
    type_keys("<Space>bN")
    eq({ h.buffer(), h.buffers() }, { "", { "a.lua", "b.lua", "c.lua" } })
  end)

  it("when a help window is open and <Space>bc is typed in it, then the help window closes", function()
    child.cmd("help help")
    eq(h.windows(), 2)
    type_keys("<Space>bc")
    eq({ h.windows(), h.buffer() }, { 1, "a.lua" })
  end)
end)

describe("Given one window", function()
  before_each(function() h.given_files({ "a.lua" }) end)
  after_each(child.stop)

  it("when <Space>wN is typed, then a new window with an empty buffer is on the right, and the file stays open on the left", function()
    type_keys("<Space>wN")
    eq({ h.windows(), h.window(), child.fn.winlayout()[1], h.buffer(), h.buffers() }, { 2, 2, "row", "", { "a.lua" } })
  end)

  it("when <Space>wsr is typed, then the same file is shown in a second window on the right", function()
    type_keys("<Space>wsr")
    eq({ h.windows(), child.fn.winlayout()[1], h.buffer() }, { 2, "row", "a.lua" })
  end)

  it("when <Space>wsb is typed, then a new window is below", function()
    type_keys("<Space>wsb")
    eq({ h.windows(), child.fn.winlayout()[1] }, { 2, "col" })
  end)

  it("when it is split and <Space>wt is typed, then the window moves to a new tab", function()
    type_keys("<Space>wsr", "<Space>wt")
    eq({ h.tabs(), h.windows() }, { 2, 1 })
  end)

  it("when <Space> w s r are typed slowly, through the popups, then a new window is on the right", function()
    h.type_slowly("<Space>", "w", "s", "r")
    eq(h.windows(), 2)
  end)
end)

describe("Given four windows in a 2 x 2 grid with the cursor in the top left one", function()
  -- Window numbers: 1 top left, 2 bottom left, 3 top right, 4 bottom right.
  before_each(function()
    h.given_files({ "a.lua" })
    type_keys("<Space>wsr", "<Space>wsb")
    child.cmd("1wincmd w")
    type_keys("<Space>wsb")
    child.cmd("1wincmd w")
    eq({ h.windows(), h.window() }, { 4, 1 })
  end)
  after_each(child.stop)

  it("when <Space>wgr is typed, then the cursor is in the top right window", function()
    type_keys("<Space>wgr")
    eq(h.window(), 3)
  end)

  it("when <Space>wgb is typed, then the cursor is in the bottom left window", function()
    type_keys("<Space>wgb")
    eq(h.window(), 2)
  end)

  it("when <Space>wgr, <Space>wgb, <Space>wgl and <Space>wgt are typed, then the cursor has gone round and is back", function()
    type_keys("<Space>wgr", "<Space>wgb")
    eq(h.window(), 4)
    type_keys("<Space>wgl")
    eq(h.window(), 2)
    type_keys("<Space>wgt")
    eq(h.window(), 1)
  end)

  it("when Ctrl-l, Ctrl-j, Ctrl-h and Ctrl-k are typed, then the cursor goes round the same way", function()
    type_keys("<C-l>", "<C-j>")
    eq(h.window(), 4)
    type_keys("<C-h>")
    eq(h.window(), 2)
    type_keys("<C-k>")
    eq(h.window(), 1)
  end)

  it("when <Space> w g r are typed slowly, through the popups, then the cursor is in the top right window", function()
    h.type_slowly("<Space>", "w", "g", "r")
    eq(h.window(), 3)
  end)

  -- A moved window takes the whole side of the screen.
  it("when <Space>wmr is typed, then the window is on the far right, as high as the screen", function()
    type_keys("<Space>wmr")
    eq({ h.window(), child.fn.winlayout()[1], child.api.nvim_win_get_height(0) > 30 }, { 4, "row", true })
  end)

  it("when <Space>wml is typed, then the window is on the far left, as high as the screen", function()
    type_keys("<Space>wgr", "<Space>wml")
    eq({ h.window(), child.fn.winlayout()[1], child.api.nvim_win_get_height(0) > 30 }, { 1, "row", true })
  end)

  it("when <Space>wmb is typed, then the window is at the bottom, as wide as the screen", function()
    type_keys("<Space>wmb")
    eq({ h.window(), child.fn.winlayout()[1], child.api.nvim_win_get_width(0) }, { 4, "col", 160 })
  end)

  it("when <Space>wmt is typed, then the window is at the top, as wide as the screen", function()
    type_keys("<Space>wgb", "<Space>wmt")
    eq({ h.window(), child.fn.winlayout()[1], child.api.nvim_win_get_width(0) }, { 1, "col", 160 })
  end)
end)

describe("Given three windows side by side with the cursor in the first", function()
  local width

  before_each(function()
    h.given_files({ ["a.lua"] = h.long_file })
    type_keys("<Space>wsr", "<Space>wsr")
    child.cmd("1wincmd w")
    eq({ h.windows(), h.window() }, { 3, 1 })
    width = child.api.nvim_win_get_width(0)
  end)
  after_each(child.stop)

  it("when <Space>wn is typed, then the cursor is in the second", function()
    type_keys("<Space>wn")
    eq(h.window(), 2)
  end)

  it("when <Space>wp is typed, then it has wrapped around to the third", function()
    type_keys("<Space>wp")
    eq(h.window(), 3)
  end)

  it("when the third was entered and <Space>ww is typed, then the cursor is back in the first", function()
    child.cmd("3wincmd w")
    type_keys("<Space>ww")
    eq(h.window(), 1)
  end)

  it("when <Space>wc is typed, then two windows remain", function()
    type_keys("<Space>wc")
    eq(h.windows(), 2)
  end)

  it("when <Space>wo is typed, then one window remains", function()
    type_keys("<Space>wo")
    eq(h.windows(), 1)
  end)

  it("when <Space> w n are typed slowly, through the popup, then the cursor is in the second", function()
    h.type_slowly("<Space>", "w", "n")
    eq(h.window(), 2)
  end)

  it("when <Space>wrw is typed, then the window is 5 columns wider and the bottom line lists the resize keys until Esc", function()
    local bottom_line = [[table.concat(vim.tbl_map(function(column) return vim.fn.screenstring(vim.o.lines, column) end, vim.fn.range(1, 28)))]]
    type_keys("<Space>wrw")
    eq(h.wait(bottom_line .. [[ == "Resize:  w wider   n narrowe"]]), true)
    eq(child.api.nvim_win_get_width(0), width + 5)
    type_keys("<Esc>")
    eq(h.wait(bottom_line .. [[:find("Resize") == nil]]), true)
  end)

  it("when <Space>wrw, w, w and n are typed, then the window is 10 columns wider: three times wider, once narrower", function()
    type_keys("<Space>wrw", "w", "w", "n", "<Esc>")
    eq(child.api.nvim_win_get_width(0), width + 10)
  end)

  it("when <Space>wrn is typed, then the window is 5 columns narrower", function()
    type_keys("<Space>wrn", "<Esc>")
    eq(child.api.nvim_win_get_width(0), width - 5)
  end)

  it("when the resize menu is open and j is typed, then the menu closes and the cursor moves down as usual", function()
    type_keys("<Space>wrw", "j")
    eq({ h.row(), child.bo.modified, child.api.nvim_win_get_width(0) }, { 2, false, width + 5 })
  end)

  it("when the resize menu was closed with Esc and w is typed, then the cursor moves to the next word as usual", function()
    type_keys("<Space>wrw", "<Esc>", "w")
    eq({ h.column() > 1, child.api.nvim_win_get_width(0) }, { true, width + 5 })
  end)

  it("when <Space> w r w are typed slowly, through the popups, then w again widens once more", function()
    h.type_slowly("<Space>", "w", "r", "w")
    type_keys("w", "<Esc>")
    eq(child.api.nvim_win_get_width(0), width + 10)
  end)

  it("when the window was widened and <Space>wre is typed, then all windows are the same size again", function()
    type_keys("<Space>wrw", "<Esc>", "<Space>wre")
    eq(math.abs(child.api.nvim_win_get_width(0) - width) <= 1, true)
  end)

  it("when <Space>wrf is typed, then the window fills the screen, and typing it again restores it", function()
    type_keys("<Space>wrf")
    eq(child.api.nvim_win_get_width(0) > 2 * width, true)
    type_keys("<Space>wrf")
    eq(child.api.nvim_win_get_width(0), width)
  end)
end)

describe("Given two windows one above the other with the cursor in the lower one", function()
  local height

  before_each(function()
    h.given_files({ "a.lua" })
    type_keys("<Space>wsb")
    height = child.api.nvim_win_get_height(0)
  end)
  after_each(child.stop)

  it("when <Space>wrt is typed, then the window is 3 lines taller", function()
    type_keys("<Space>wrt", "<Esc>")
    eq(child.api.nvim_win_get_height(0), height + 3)
  end)

  it("when <Space>wrs and s are typed, then the window is 6 lines shorter", function()
    type_keys("<Space>wrs", "s", "<Esc>")
    eq(child.api.nvim_win_get_height(0), height - 6)
  end)
end)

describe("Given one tab", function()
  before_each(function() h.given_files({ "a.lua" }) end)
  after_each(child.stop)

  it("when <Space>tN is typed, then there are two tabs and the new one is current", function()
    type_keys("<Space>tN")
    eq({ h.tabs(), h.tab() }, { 2, 2 })
  end)

  it("when <Space>tc is typed, then the only tab stays open", function()
    type_keys("<Space>tc")
    eq(h.tabs(), 1)
  end)
end)

describe("Given three tabs with the third one current", function()
  before_each(function()
    h.given_files({ "a.lua" })
    type_keys("<Space>tN", "<Space>tN")
    eq({ h.tabs(), h.tab() }, { 3, 3 })
  end)
  after_each(child.stop)

  it("when <Space>tn is typed, then it has wrapped around to the first", function()
    type_keys("<Space>tn")
    eq(h.tab(), 1)
  end)

  it("when <Space>tp is typed, then the second is current", function()
    type_keys("<Space>tp")
    eq(h.tab(), 2)
  end)

  it("when the first was entered and <Space>tt is typed, then the third is current again", function()
    type_keys("<Space>tn")
    type_keys("<Space>tt")
    eq(h.tab(), 3)
  end)

  it("when <Space>tc is typed, then two tabs remain", function()
    type_keys("<Space>tc")
    eq(h.tabs(), 2)
  end)

  it("when <Space>to is typed, then one tab remains", function()
    type_keys("<Space>to")
    eq(h.tabs(), 1)
  end)

  it("when <Space> t p are typed slowly, through the popup, then the second is current", function()
    h.type_slowly("<Space>", "t", "p")
    eq(h.tab(), 2)
  end)
end)
