-- Per-language tooling. To support another language, add entries to the five tables below.
-- Everything listed here is downloaded automatically (also by `./install.sh nvim`).

local M = {}

-- 1. Syntax parsers: highlighting and text objects. Names: `:help nvim-treesitter` or :TSInstall <Tab>.
local parsers = {
  "bash",
  "css",
  "diff",
  "dockerfile",
  "git_config",
  "git_rebase",
  "gitcommit",
  "gitignore",
  "go",
  "gomod",
  "gosum",
  "gotmpl",
  "gowork",
  "hcl",
  "helm",
  "html",
  "javascript",
  "jsdoc",
  "json",
  "make",
  "proto",
  "regex",
  "sql",
  "terraform",
  "toml",
  "tsx",
  "typescript",
  "yaml",
}

-- 2. Language servers: completion, diagnostics, go-to-definition, rename.
--    Key = server name from nvim-lspconfig (`:help lspconfig-all`), value = settings that
--    override its defaults ({} means "use the defaults").
local servers = {
  gopls = {
    -- templateExtensions: gopls also reads Go templates, e.g. to go to a named template's definition.
    settings = { gopls = { staticcheck = true, templateExtensions = { "tmpl", "gotmpl" } } },
  },
  golangci_lint_ls = {},
  vtsls = {}, -- TypeScript and JavaScript
  eslint = {},
  terraformls = {},
  dockerls = {},
  helm_ls = {},
  bashls = {},
  buf_ls = {}, -- Protobuf; the server is part of the `buf` program
  marksman = {}, -- Markdown links and headings
  yamlls = {
    settings = {
      yaml = {
        schemaStore = { enable = false, url = "" }, -- schemas come from SchemaStore.nvim instead
        schemas = require("schemastore").yaml.schemas(),
      },
    },
  },
  jsonls = {
    settings = {
      json = { schemas = require("schemastore").json.schemas(), validate = { enable = true } },
    },
  },
  lua_ls = { -- for editing this configuration
    settings = {
      Lua = {
        runtime = { version = "LuaJIT" },
        workspace = { checkThirdParty = false, library = { vim.env.VIMRUNTIME } },
        diagnostics = { globals = { "vim", "Snacks", "MiniIcons", "MiniJump2d" } },
      },
    },
  },
}

-- 3. Programs Mason installs: the server binaries for table 2 and the formatters for table 4.
--    Names: the :Mason window.
local tools = {
  "gopls",
  "golangci-lint",
  "golangci-lint-langserver",
  "goimports",
  "vtsls",
  "eslint-lsp",
  "prettier",
  "terraform-ls",
  "dockerfile-language-server",
  "helm-ls",
  "bash-language-server",
  "buf", -- Protobuf: language server, linter and formatter in one program
  "shellcheck",
  "shfmt",
  "yaml-language-server",
  "json-lsp",
  "marksman",
  "lua-language-server",
  "stylua",
}

-- 4. Formatters run on save, by filetype. Names: `:help conform-formatters`.
--    A filetype that is not listed is never changed on save.
local formatters = {
  go = { "goimports" }, -- add "gofumpt" here (and to `tools`) for the stricter style
  javascript = { "prettier" },
  javascriptreact = { "prettier" },
  typescript = { "prettier" },
  typescriptreact = { "prettier" },
  json = { "prettier" },
  jsonc = { "prettier" },
  yaml = { "prettier" },
  markdown = { "prettier" },
  css = { "prettier" },
  html = { "prettier" },
  terraform = { "terraform_fmt" }, -- uses the `terraform` binary on PATH
  ["terraform-vars"] = { "terraform_fmt" },
  proto = { "buf" },
  sh = { "shfmt" },
  bash = { "shfmt" },
  lua = { "stylua" },
}

-- 5. File types that Neovim does not recognise by itself, or recognises as something else.
--    Same shape as the argument of `:help vim.filetype.add()`.
local filetypes = {
  extension = {
    -- Go templates. What surrounds the template actions is highlighted as the language the file
    -- name announces: config.yaml.tmpl as YAML, page.html.tmpl as HTML.
    tmpl = "gotmpl",
    gotmpl = "gotmpl",
    gohtml = "gotmpl",
  },
  pattern = {
    -- Helm templates are YAML with Go templating; with their own filetype the Helm language
    -- server handles them instead of the YAML one.
    [".*/templates/.*%.ya?ml"] = "helm",
    [".*/templates/.*%.tpl"] = "helm",
    ["helmfile.*%.ya?ml"] = "helm",
  },
}

-- Wiring: the tables above are handed to the plugins. Rarely needs editing. ----------------------

vim.filetype.add(filetypes)

require("mason").setup() -- also puts Mason's bin directory on Neovim's PATH
require("mason-tool-installer").setup({ ensure_installed = tools })

-- Go templates: nvim/queries/gotmpl/injections.scm asks this directive which language surrounds
-- the template actions. The answer comes from the file name without its last extension.
local inner_language = {} ---@type table<string, string|false>
vim.treesitter.query.add_directive("set-inner-language!", function(_, _, source, _, metadata)
  if type(source) ~= "number" then return end
  local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(source), ":t:r") -- config.yaml.tmpl -> config.yaml
  if inner_language[name] == nil then
    local ok, filetype = pcall(vim.filetype.match, { filename = name })
    local language = ok and filetype and vim.treesitter.language.get_lang(filetype)
    inner_language[name] = language ~= "gotmpl" and language or false
  end
  if inner_language[name] then metadata["injection.language"] = inner_language[name] end
end, {})

-- Parsers: install the missing ones, then start highlighting for any filetype that has a parser.
require("nvim-treesitter").install(parsers)
vim.api.nvim_create_autocmd("FileType", {
  callback = function(event) pcall(vim.treesitter.start, event.buf) end,
})

-- Language servers: built-in client, settings merged over nvim-lspconfig's defaults.
for name, settings in pairs(servers) do
  vim.lsp.config(name, settings)
end
vim.lsp.enable(vim.tbl_keys(servers))

-- Completion menu. Keys: <C-n>/<C-p> select, <C-y> accept, <C-Space> open, <C-e> close.
-- For Enter-to-accept change the preset to "enter" (`:help blink-cmp-config-keymap`).
require("blink.cmp").setup({
  keymap = { preset = "default" },
  signature = { enabled = true }, -- show the function signature while typing arguments
  sources = {
    default = { "lsp", "path", "snippets", "buffer" },
    per_filetype = { sql = { "dadbod", "buffer" } },
    providers = { dadbod = { name = "Dadbod", module = "vim_dadbod_completion.blink" } },
  },
})

-- Formatting. On save only the formatters from table 4 run; <Space>cf additionally falls back
-- to the language server. <Space>usf switches format-on-save off and on.
vim.g.format_on_save = true
require("conform").setup({
  formatters_by_ft = formatters,
  formatters = {
    -- Run prettier only inside a project that uses it: one with a .prettierrc* file or a
    -- "prettier" key in package.json. Other projects are never reformatted.
    prettier = { require_cwd = true },
  },
  format_on_save = function()
    if vim.g.format_on_save then return { timeout_ms = 2000, lsp_format = "never" } end
  end,
})

-- Blocking install of everything above; called by `./install.sh nvim`.
function M.install()
  require("nvim-treesitter").install(parsers):wait(300000)
  vim.cmd("MasonToolsInstallSync")
end

return M
