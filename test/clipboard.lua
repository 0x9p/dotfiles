-- Loaded by the Neovim under test before its configuration: a system clipboard that lives in
-- memory. Without it every copy made by a test would overwrite what the user has copied.

local stored = { {}, "v" }
local function copy(lines, regtype) stored = { lines, regtype } end
local function paste() return stored end

vim.g.clipboard = {
  name = "in memory (tests)",
  copy = { ["+"] = copy, ["*"] = copy },
  paste = { ["+"] = paste, ["*"] = paste },
}
