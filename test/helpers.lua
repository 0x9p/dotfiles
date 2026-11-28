-- Shared by the *_spec.lua files: the Neovim that is being tested, and short ways to ask it things.
--
-- Each test case gets a fresh Neovim (the "child") that loads the configuration from this
-- repository exactly as a normal start does. A case reads as GIVEN / WHEN / THEN:
--
--   describe("Given three open files, a on screen", function()
--     before_each(function() h.given_files({ "a.lua", "b.lua", "c.lua" }) end)   -- GIVEN
--     it("when <Space>bn is typed, then b is on screen", function()
--       child.type_keys("<Space>bn")                                             -- WHEN
--       eq(h.buffer(), "b.lua")                                                  -- THEN
--     end)
--   end)

local H = {}

local child = MiniTest.new_child_neovim()
H.child = child
H.eq = MiniTest.expect.equality

local repo = vim.fn.getcwd()
-- Test files are written here, inside the sandbox that test/nv sets up.
local work = vim.fs.joinpath(vim.fn.stdpath("cache"), "dotfiles-test-files")

local start -- defined below

--- Two hundred numbered lines: enough to scroll.
H.long_file = {}
for i = 1, 200 do
  H.long_file[i] = ("    local x%d = (foo) -- line %d"):format(i, i)
end

--- GIVEN a fresh Neovim, started in an empty directory that holds `files` and has them open.
--- `files` is a list of names, or a map from name to the list of lines to put in the file.
--- The first name (in alphabetical order for a map) is the file on screen.
function H.given_files(files)
  vim.fn.delete(work, "rf")
  vim.fn.mkdir(work, "p")
  local names = {}
  for key, value in pairs(files) do
    local name = type(key) == "number" and value or key
    local lines = type(key) == "number" and { "local " .. name:sub(1, 1) .. " = 1" } or value
    vim.fn.writefile(lines, vim.fs.joinpath(work, name))
    names[#names + 1] = name
  end
  table.sort(names)
  vim.uv.fs_copyfile(vim.fs.joinpath(repo, "nvim", ".stylua.toml"), vim.fs.joinpath(work, ".stylua.toml"))
  vim.fn.writefile({ "{}" }, vim.fs.joinpath(work, ".luarc.json")) -- marks the directory as a Lua project
  start()
  child.cmd("args " .. table.concat(names, " "))
end

--- GIVEN a fresh Neovim, started in a directory that holds one git repository per name. Each
--- repository has a committed README.md and a new file notes.md that is not committed.
function H.given_repositories(names)
  vim.fn.delete(work, "rf")
  for _, name in ipairs(names) do
    local dir = vim.fs.joinpath(work, name)
    vim.fn.mkdir(dir, "p")
    vim.fn.writefile({ "# " .. name, "", "First line.", "Second line." }, vim.fs.joinpath(dir, "README.md"))
    local git = { "git", "-C", dir, "-c", "user.name=Test", "-c", "user.email=test@example.com" }
    for _, args in ipairs({ { "init", "--quiet" }, { "add", "." }, { "commit", "--quiet", "--message", "Start" } }) do
      local result = vim.system(vim.list_extend(vim.deepcopy(git), args), { text = true }):wait()
      assert(result.code == 0, result.stderr)
    end
    vim.fn.writefile({ "A new file." }, vim.fs.joinpath(dir, "notes.md"))
  end
  start()
end

--- Output of `git <args>` in the repository `name`, as a list of lines.
function H.git(name, args)
  local result = vim.system(vim.list_extend({ "git", "-C", vim.fs.joinpath(work, name) }, args), { text = true }):wait()
  return vim.split(vim.trim(result.stdout), "\n", { trimempty = true })
end

--- Starts the Neovim under test in the directory of test files.
function start()
  -- `-i NONE`: no history from earlier runs (jumps, registers, marks) leaks into a case.
  local clipboard = "luafile " .. vim.fs.joinpath(repo, "test", "clipboard.lua")
  local executable = vim.fs.joinpath(repo, "test", "child-nvim")
  child.restart({ "-i", "NONE", "--cmd", clipboard }, { nvim_executable = executable, connection_timeout = 20000 })
  child.o.lines, child.o.columns = 45, 160
  -- The child has no terminal attached. UIEnter is the event a terminal causes; a few plugins
  -- finish their setup on it (the picker, the input box).
  child.cmd("doautocmd UIEnter")
  child.cmd("cd " .. vim.fn.fnameescape(work))
end

--- GIVEN the cursor on line `row`, in column `column` (the first one when left out). Part of the
--- preparation of a case, so no key is typed for it.
function H.cursor(row, column) child.api.nvim_win_set_cursor(0, { row, (column or 1) - 1 }) end

--- GIVEN a change to the text: the character under the cursor is removed. No key is typed for it.
function H.change_here() child.cmd("normal! x") end

--- Types keys without the check that child.type_keys makes for error messages. For keys whose
--- plugin leaves a harmless message behind that the user never sees: jumping to a git change
--- records "No fold found" when it tries to open folds at the new place.
function H.type_quietly(keys) child.api.nvim_input(keys) end

--- Types the keys one at a time with a pause long enough for the popup to open in between.
function H.type_slowly(...) child.type_keys(700, ...) end

--- Waits until the Lua expression `code` is true in the child. Returns whether it became true.
function H.wait(code, timeout)
  return vim.wait(timeout or 10000, function() return child.lua_get(code) and true or false end, 100)
end

--- Name of the file in the current window.
function H.buffer() return child.lua_get("vim.fs.basename(vim.api.nvim_buf_get_name(0))") end

--- Names of all listed files, sorted.
function H.buffers()
  return child.lua_get([[(function()
    local names = {}
    for _, buf in ipairs(vim.api.nvim_list_bufs()) do
      local name = vim.api.nvim_buf_get_name(buf)
      if vim.bo[buf].buflisted and name ~= "" then names[#names + 1] = vim.fs.basename(name) end
    end
    table.sort(names)
    return names
  end)()]])
end

function H.window() return child.fn.winnr() end
function H.windows() return child.fn.winnr("$") end
function H.tab() return child.fn.tabpagenr() end
function H.tabs() return child.fn.tabpagenr("$") end
function H.row() return child.fn.line(".") end
function H.column() return child.fn.col(".") end
function H.line(number) return child.fn.getline(number or ".") end
function H.filetype() return child.bo.filetype end

--- Title of the open picker, after waiting for it; false when none opened.
function H.picker()
  if not H.wait("Snacks.picker.get()[1] ~= nil", 5000) then return false end
  return child.lua_get("Snacks.picker.get()[1].title")
end

--- Number of entries listed in the open picker (those that match what was typed into it), after
--- waiting for at least `least` of them.
function H.picker_count(least)
  local listed = "Snacks.picker.get()[1] and Snacks.picker.get()[1].list:count() or 0"
  H.wait(("(%s) >= %d"):format(listed, least or 1), 10000)
  return child.lua_get(listed)
end

--- Waits until the open picker lists exactly `count` entries. Returns whether it did.
function H.picker_lists(count) return H.wait(("Snacks.picker.get()[1] ~= nil and Snacks.picker.get()[1].list:count() == %d"):format(count), 10000) end

--- Filetypes of the floating windows that are open.
function H.floats()
  return child.lua_get([[(function()
    local types = {}
    for _, win in ipairs(vim.api.nvim_list_wins()) do
      if vim.api.nvim_win_get_config(win).relative ~= "" then
        types[#types + 1] = vim.bo[vim.api.nvim_win_get_buf(win)].filetype
      end
    end
    return types
  end)()]])
end

--- The keys from `keys` that have a mapping in `mode`, other than the one that switches a key off.
function H.mapped(mode, keys)
  return child.lua_get(
    [[(function(mode, keys)
      return vim.tbl_filter(function(key)
        local mapping = vim.fn.maparg(vim.keycode(key), mode, false, true)
        return next(mapping) ~= nil and mapping.desc ~= "which_key_ignore"
      end, keys)
    end)(...)]],
    { mode, keys }
  )
end

--- Every key that does something in `mode` ("n" normal, "x" on a selection, "o" after a verb), as
--- Neovim's own command or through a mapping: the letters and symbols, and for n and x Ctrl with a
--- letter. The digits 1-9 are counts and are left out. Sorted.
function H.working_keys(mode)
  return child.lua_get(
    [[(function(mode)
      local keys = {}
      for byte = 32, 126 do
        local key = vim.fn.keytrans(string.char(byte))
        if not key:match("^[1-9]$") then keys[#keys + 1] = key end
      end
      if mode ~= "o" then
        for letter in ("abcdefghjklnopqrstuvwxyz]^"):gmatch(".") do
          keys[#keys + 1] = "<C-" .. letter .. ">"
        end
      end
      local working = vim.tbl_filter(function(key) return vim.fn.maparg(vim.keycode(key), mode, false, true).desc ~= "which_key_ignore" end, keys)
      table.sort(working)
      return working
    end)(...)]],
    { mode }
  )
end

return H
