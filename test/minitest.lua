-- Entry point of `test/run`: runs test/*_spec.lua with mini.test (part of mini.nvim, which the
-- configuration already installs). SPEC=name limits the run to test/name_spec.lua.

local MiniTest = require("mini.test")
MiniTest.setup()
MiniTest.run({
  collect = {
    find_files = function() return vim.fn.globpath("test", (vim.env.SPEC or "*") .. "_spec.lua", true, true) end,
  },
})
