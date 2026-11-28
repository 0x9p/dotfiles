-- <Space>c: the language server, formatting, commenting.

local h = dofile("test/helpers.lua")
local child, eq = h.child, h.eq
local type_keys = child.type_keys

local module = {
  "local M = {}",
  "",
  "function M.list() return {} end",
  "",
  "function M.repos()",
  "  local repos = M.list()",
  "  return repos",
  "end",
  "",
  "function M.other()",
  "        local unused = M.list()",
  "end",
  "local spare = 1",
  "",
  "return M",
}

--- GIVEN the module on screen and its language server ready to answer.
local function given_module_with_language_server()
  h.given_files({ ["mod.lua"] = module })
  eq(h.wait("#vim.lsp.get_clients({ bufnr = 0, name = 'lua_ls' }) == 1", 30000), true)
  -- Attached is not yet ready: wait until the server can list the symbols of the file.
  child.lua([[
    _G.server_ready = false
    local function ask()
      vim.lsp.buf_request(0, "textDocument/documentSymbol", { textDocument = vim.lsp.util.make_text_document_params() }, function(_, result)
        if result and #result > 0 then _G.server_ready = true else vim.defer_fn(ask, 300) end
      end)
    end
    ask()
  ]])
  eq(h.wait("_G.server_ready", 60000), true)
end

describe("Given a Lua module whose language server is ready", function()
  before_each(given_module_with_language_server)
  after_each(child.stop)

  it("when the cursor is on a call of M.list and <Space>cgd is typed, then it is on the definition", function()
    child.fn.cursor(6, 21)
    type_keys("<Space>cgd")
    eq(h.wait("vim.fn.line('.') == 3"), true)
  end)

  it("when the cursor is on M.list and <Space>cgu is typed, then its usages are listed", function()
    child.fn.cursor(3, 13)
    type_keys("<Space>cgu")
    eq(h.picker_count(2) >= 2, true)
  end)

  it("when <Space>csf is typed, then the symbols of the file are listed", function()
    type_keys("<Space>csf")
    eq({ h.picker(), h.picker_count(3) >= 3 }, { "Lsp Symbols", true })
  end)

  it("when <Space>csw is typed, then the symbol search of the workspace opens", function()
    type_keys("<Space>csw")
    eq(h.picker() ~= false, true)
  end)

  it("when <Space>cef is typed, then the warnings of the file are listed", function()
    eq(h.wait("#vim.diagnostic.get(0) > 0", 30000), true)
    type_keys("<Space>cef")
    eq(h.picker_count(1) >= 1, true)
  end)

  it("when <Space>cew is typed, then the warnings of the workspace are listed", function()
    eq(h.wait("#vim.diagnostic.get(0) > 0", 30000), true)
    type_keys("<Space>cew")
    eq(h.picker_count(1) >= 1, true)
  end)

  it("when the cursor is on M.list and <Space>cd is typed, then its documentation is shown", function()
    child.fn.cursor(6, 21)
    type_keys("<Space>cd")
    eq(h.wait("#vim.tbl_filter(function(win) return vim.api.nvim_win_get_config(win).relative ~= '' end, vim.api.nvim_list_wins()) > 0"), true)
  end)

  it("when the cursor is on M.list and K is typed, then nothing opens: <Space>cd is the one key for the documentation", function()
    child.fn.cursor(6, 21)
    type_keys("K")
    eq(h.wait("#vim.tbl_filter(function(win) return vim.api.nvim_win_get_config(win).relative ~= '' end, vim.api.nvim_list_wins()) > 0", 1500), false)
  end)

  it("when the cursor is on M.list, <Space>cr is typed and a new name entered, then every use is renamed", function()
    child.fn.cursor(6, 21)
    type_keys("<Space>cr")
    eq(h.wait("vim.bo.filetype == 'snacks_input'"), true)
    type_keys("<C-u>", "items", "<CR>")
    eq(h.wait("vim.fn.getline(3) == 'function M.items() return {} end'"), true)
    eq({ h.line(6), vim.trim(h.line(11)) }, { "  local repos = M.items()", "local unused = M.items()" })
  end)

  it("when <Space>cen is typed from the top, then the cursor is on the first warning, and n and p step on without the prefix", function()
    eq(h.wait("#vim.diagnostic.get(0) >= 2", 30000), true)
    type_keys("<Space>cen")
    eq(h.wait("vim.fn.line('.') == 11"), true)
    type_keys("n")
    eq(h.wait("vim.fn.line('.') == 13"), true)
    type_keys("p")
    eq(h.wait("vim.fn.line('.') == 11"), true)
    type_keys("<Esc>")
  end)

  it("when the cursor is on the last warning and <Space>cep is typed, then it is on the one before", function()
    eq(h.wait("#vim.diagnostic.get(0) >= 2", 30000), true)
    h.cursor(13)
    type_keys("<Space>cep", "<Esc>")
    eq(h.wait("vim.fn.line('.') == 11"), true)
  end)

  it("when the error menu is open and j is typed, then the menu closes and the cursor moves down as usual", function()
    eq(h.wait("#vim.diagnostic.get(0) >= 1", 30000), true)
    type_keys("<Space>cen")
    local row = h.row()
    type_keys("j")
    eq({ h.row(), child.bo.modified }, { row + 1, false })
  end)

  it("when <Space> c g d are typed slowly, through the popups, on a call of M.list, then the cursor is on the definition", function()
    child.fn.cursor(6, 21)
    h.type_slowly("<Space>", "c", "g", "d")
    eq(h.wait("vim.fn.line('.') == 3"), true)
  end)

  it("when the cursor is on an unused variable and <Space>ca is typed, then code actions are offered", function()
    eq(h.wait("#vim.diagnostic.get(0) > 0", 30000), true)
    child.fn.cursor(11, 15)
    type_keys("<Space>ca")
    eq(h.picker_count(1) >= 1, true)
  end)
end)

describe("Given a Lua module with a badly indented line", function()
  before_each(function() h.given_files({ ["mod.lua"] = module }) end)
  after_each(child.stop)

  it("when <Space>cf is typed, then the file is formatted", function()
    type_keys("<Space>cf")
    eq(h.wait("vim.fn.getline(10) == 'function M.other() local unused = M.list() end'"), true)
  end)

  it("when the file is saved, then it is formatted", function()
    child.cmd("write")
    eq(h.line(10), "function M.other() local unused = M.list() end")
  end)

  it("when format on save was switched off with <Space>usf and the file is saved, then it is left as it is", function()
    type_keys("<Space>usf")
    child.cmd("write")
    eq(h.line(11), "        local unused = M.list()")
  end)

  it("when <Space>cc is typed on a line, then the line is a comment, and code again after typing it again", function()
    h.cursor(6)
    type_keys("<Space>cc")
    eq(h.line(6), "  -- local repos = M.list()")
    type_keys("<Space>cc")
    eq(h.line(6), "  local repos = M.list()")
  end)

  it("when 3<Space>cc is typed, then three lines are comments", function()
    h.cursor(6)
    type_keys("3<Space>cc")
    eq({ h.line(6), h.line(7), h.line(8), h.line(9) }, { "--   local repos = M.list()", "--   return repos", "-- end", "" })
  end)

  it("when two lines are selected and <Space>cc is typed, then both are comments", function()
    h.cursor(6)
    type_keys("V", "j", "<Space>cc")
    eq({ h.line(6), h.line(7), h.line(8) }, { "  -- local repos = M.list()", "  -- return repos", "end" })
  end)

  it("when Ctrl-c is typed on a line, then the line is a comment", function()
    h.cursor(6)
    type_keys("<C-c>")
    eq(h.line(6), "  -- local repos = M.list()")
  end)

  it("when <Space> c c are typed slowly, through the popup, then the line is a comment", function()
    h.cursor(6)
    h.type_slowly("<Space>", "c", "c")
    eq(h.line(6), "  -- local repos = M.list()")
  end)
end)

describe("Given a Protobuf file with a message whose fields are badly aligned", function()
  local proto = {
    'syntax = "proto3";',
    "",
    "package shop.v1;",
    "",
    "message Item {",
    "        string name = 1;",
    "  int64    price   = 2;",
    "}",
    "",
    "message Order {",
    "  Item item = 1;",
    "}",
  }

  before_each(function() h.given_files({ ["shop.proto"] = proto }) end)
  after_each(child.stop)

  it(
    "then the file is recognised as Protobuf and coloured by its syntax parser",
    function() eq({ child.bo.filetype, child.lua_get("vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()] ~= nil") }, { "proto", true }) end
  )

  it(
    "then the Protobuf language server attaches",
    function() eq(h.wait("#vim.lsp.get_clients({ bufnr = 0, name = 'buf_ls' }) == 1", 30000), true) end
  )

  it("when the cursor is on the use of Item and <Space>cgd is typed, then it is on the message Item", function()
    eq(h.wait("#vim.lsp.get_clients({ bufnr = 0, name = 'buf_ls' }) == 1", 30000), true)
    local arrived = false
    for _ = 1, 30 do -- the server needs a moment before it can answer
      child.fn.cursor(11, 4)
      type_keys("<Space>cgd")
      if h.wait("vim.fn.line('.') == 5", 1000) then
        arrived = true
        break
      end
      if child.lua_get("Snacks.picker.get()[1] ~= nil") then type_keys("<Esc>", "<Esc>") end
    end
    eq(arrived, true)
  end)

  it("when the file is saved, then it is formatted", function()
    child.cmd("write")
    eq({ h.line(6), h.line(7) }, { "  string name = 1;", "  int64 price = 2;" })
  end)

  it("when <Space>cf is typed, then the file is formatted", function()
    type_keys("<Space>cf")
    eq(h.wait("vim.fn.getline(7) == '  int64 price = 2;'"), true)
  end)
end)

describe("Given the Go template config.yaml.tmpl: YAML with template actions in it", function()
  local template = {
    "name: {{ .Name }}",
    "{{- if .Debug }}",
    "debug: true",
    "{{- end }}",
    "port: 8080",
  }
  --- The syntax captures under a position, as "language:capture".
  local function captures(row, column)
    return child.lua_get(
      ("vim.tbl_map(function(c) return c.lang .. ':' .. c.capture end, vim.treesitter.get_captures_at_pos(0, %d, %d))"):format(row - 1, column - 1)
    )
  end

  before_each(function()
    h.given_files({ ["config.yaml.tmpl"] = template })
    child.lua("vim.treesitter.get_parser(0):parse(true)")
  end)
  after_each(child.stop)

  it("then the file is recognised as a Go template", function() eq(child.bo.filetype, "gotmpl") end)

  it("then a template action is coloured as a template", function() eq(captures(1, 11), { "gotmpl:variable.member" }) end)

  it(
    "then the text around the actions is coloured as YAML: a key, a number",
    function() eq({ vim.tbl_contains(captures(3, 1), "yaml:property"), captures(5, 7) }, { true, { "yaml:number" } }) end
  )

  it("when <Space>cc is typed on a template action, then it becomes a template comment", function()
    h.cursor(2)
    type_keys("<Space>cc")
    eq(h.line(2), "{{/* {{- if .Debug }} */}}")
  end)

  it("when <Space>cc is typed on a YAML line, then it becomes a YAML comment", function()
    h.cursor(3)
    type_keys("<Space>cc")
    eq(h.line(3), "# debug: true")
  end)

  it("when the file is saved, then it is left as it is: templates are not formatted", function()
    child.api.nvim_buf_set_lines(0, 4, 5, true, { "port:     8080" })
    child.cmd("write")
    eq(h.line(5), "port:     8080")
  end)
end)

describe("Given Go templates with other names", function()
  after_each(child.stop)

  local function injected()
    return child.lua_get("(function() local parser = vim.treesitter.get_parser(0) parser:parse(true) return vim.tbl_keys(parser:children()) end)()")
  end

  it("when page.html.tmpl is opened, then the text around the actions is HTML", function()
    h.given_files({ ["page.html.tmpl"] = { "<h1>{{ .Title }}</h1>" } })
    eq({ child.bo.filetype, injected() }, { "gotmpl", { "html" } })
  end)

  it("when Dockerfile.tmpl is opened, then the text around the actions is a Dockerfile", function()
    h.given_files({ ["Dockerfile.tmpl"] = { "FROM golang:{{ .GoVersion }}" } })
    eq({ child.bo.filetype, injected() }, { "gotmpl", { "dockerfile" } })
  end)

  it("when mail.gotmpl is opened, then it is a Go template with no other language in it", function()
    h.given_files({ ["mail.gotmpl"] = { "Hello {{ .Name }}," } })
    eq({ child.bo.filetype, injected() }, { "gotmpl", {} })
  end)

  it("when templates/deployment.yaml is opened, then it is a Helm template, not a Go template", function()
    h.given_files({ "a.lua" })
    child.fn.mkdir("templates")
    child.fn.writefile({ "kind: Deployment" }, "templates/deployment.yaml")
    child.cmd("edit templates/deployment.yaml")
    eq(child.bo.filetype, "helm")
  end)
end)

describe("Given a Go module with the template page.html.tmpl, which defines and uses the named template `title`", function()
  before_each(function()
    h.given_files({
      ["go.mod"] = { "module example.com/shop", "", "go 1.24" },
      ["main.go"] = { "package main", "", "func main() {}" },
      ["page.html.tmpl"] = { '{{ define "title" }}<h1>{{ .Title }}</h1>{{ end }}', "<body>", '{{ template "title" . }}', "</body>" },
    })
    child.cmd("edit page.html.tmpl")
  end)
  after_each(child.stop)

  it(
    "then the Go language server attaches to the template",
    function() eq(h.wait("#vim.lsp.get_clients({ bufnr = 0, name = 'gopls' }) == 1", 30000), true) end
  )

  it("when the cursor is on the use of `title` and <Space>cgd is typed, then it is on the definition of `title`", function()
    eq(h.wait("#vim.lsp.get_clients({ bufnr = 0, name = 'gopls' }) == 1", 30000), true)
    local arrived = false
    for _ = 1, 30 do -- the server needs a moment before it can answer
      child.fn.cursor(3, 14)
      type_keys("<Space>cgd")
      if h.wait("vim.fn.line('.') == 1", 1000) then
        arrived = true
        break
      end
      if child.lua_get("Snacks.picker.get()[1] ~= nil") then type_keys("<Esc>", "<Esc>") end
    end
    eq(arrived, true)
  end)
end)
