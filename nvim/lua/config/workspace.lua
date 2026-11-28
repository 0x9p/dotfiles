-- Multi-repository workspace.
--
-- Neovim is started in a directory that holds several git repositories side by side:
--
--     my-feature/             <- the current directory, "the workspace"
--       api-service/.git
--       web-app/.git
--
-- Searching (files, grep) covers the whole workspace. Git actions always apply to the
-- repository of the file being edited, so the current directory never has to change.
-- repos() and changes() give the overview across all repositories at once.
--
-- The keys that call these functions are in keymaps.lua, under <Space>g.

local M = {}

-- How many directory levels below the workspace are searched for repositories.
local MAX_DEPTH = 4

--- Root of the repository that contains the current buffer, or the current directory when the
--- buffer is not a file. Returns nil outside of any repository.
function M.root()
  local dir
  if vim.bo.filetype == "oil" then
    dir = require("oil").get_current_dir()
  elseif vim.bo.buftype == "" and vim.api.nvim_buf_get_name(0) ~= "" then
    dir = vim.fs.dirname(vim.api.nvim_buf_get_name(0))
  end
  return vim.fs.root(dir or vim.uv.cwd(), ".git")
end

--- Absolute paths of every repository in the workspace.
function M.list()
  local cwd = vim.uv.cwd()
  if vim.fn.executable("fd") == 0 then
    vim.notify("`fd` is required to find repositories (brew install fd)", vim.log.levels.ERROR)
    return {}
  end
  -- A repository is any directory that contains `.git` (a directory, or a file for worktrees).
  local found = vim
    .system({
      "fd",
      "--glob",
      ".git",
      "--hidden",
      "--no-ignore",
      "--prune",
      "--absolute-path",
      "--max-depth",
      tostring(MAX_DEPTH),
      "--exclude",
      "node_modules",
    }, { cwd = cwd, text = true })
    :wait()
  local repos = {}
  for path in vim.gsplit(found.stdout or "", "\n", { trimempty = true }) do
    repos[#repos + 1] = vim.fs.dirname((path:gsub("/$", "")))
  end
  if #repos == 0 then
    repos = { vim.fs.root(cwd, ".git") } -- started somewhere inside a single repository
  end
  table.sort(repos)
  return repos
end

--- Runs `git <args>` in all repositories in parallel. Returns { [repo] = output }.
local function git_all(repos, args)
  local jobs = {}
  for _, repo in ipairs(repos) do
    jobs[repo] = vim.system(vim.list_extend({ "git", "-C", repo }, args), { text = true })
  end
  local output = {}
  for repo, job in pairs(jobs) do
    output[repo] = job:wait().stdout or ""
  end
  return output
end

--- Picker: every repository with its branch, commits ahead/behind and number of changed files.
--- Enter opens Neogit there, Ctrl-f finds files in it, Ctrl-g greps in it.
function M.repos()
  local repos = M.list()
  local status = git_all(repos, { "status", "--porcelain=v2", "--branch" })

  local items, name_width, branch_width = {}, 0, 0
  for _, repo in ipairs(repos) do
    local item = { repo = repo, name = vim.fs.basename(repo), branch = "?", changes = 0 }
    for line in vim.gsplit(status[repo], "\n", { trimempty = true }) do
      if line:find("^# branch%.head ") then
        item.branch = line:sub(15)
      elseif line:find("^# branch%.ab ") then
        item.ahead, item.behind = line:match("%+(%d+) %-(%d+)")
      elseif not line:find("^#") then
        item.changes = item.changes + 1
      end
    end
    item.text = item.name .. " " .. item.branch
    name_width = math.max(name_width, #item.name)
    branch_width = math.max(branch_width, #item.branch)
    items[#items + 1] = item
  end
  -- Repositories with changes first, then alphabetically.
  table.sort(items, function(a, b)
    if (a.changes > 0) ~= (b.changes > 0) then return a.changes > 0 end
    return a.name < b.name
  end)

  local function open(action)
    return function(picker, item)
      picker:close()
      if item then action(item.repo) end
    end
  end

  Snacks.picker({
    title = "Repositories   ⏎ git   ^f files   ^g grep",
    items = items,
    format = function(item)
      local align = Snacks.picker.util.align
      local sync = ""
      if item.ahead and item.ahead ~= "0" then sync = sync .. "↑" .. item.ahead end
      if item.behind and item.behind ~= "0" then sync = sync .. "↓" .. item.behind end
      return {
        { align(item.name, name_width + 2), "SnacksPickerDirectory" },
        { align(item.branch, branch_width + 2), "SnacksPickerGitBranch" },
        { align(sync, 8), "SnacksPickerGitStatusStaged" },
        item.changes > 0 and { item.changes .. " changed", "SnacksPickerGitStatusModified" }
          or { "clean", "SnacksPickerComment" },
      }
    end,
    preview = function(ctx)
      Snacks.picker.preview.cmd(
        { "sh", "-c", "git status --short --branch && echo && git log --oneline -n 20" },
        ctx,
        { cwd = ctx.item.repo }
      )
    end,
    confirm = open(function(repo) require("neogit").open({ cwd = repo }) end),
    actions = {
      repo_files = open(function(repo) Snacks.picker.files({ cwd = repo }) end),
      repo_grep = open(function(repo) Snacks.picker.grep({ cwd = repo }) end),
    },
    win = {
      input = {
        keys = {
          ["<c-f>"] = { "repo_files", mode = { "n", "i" } },
          ["<c-g>"] = { "repo_grep", mode = { "n", "i" } },
        },
      },
    },
  })
end

--- Picker: every changed file in every repository, with a diff preview.
--- Enter opens the file, Tab stages or unstages it. Type a repository name to narrow the list.
function M.changes()
  Snacks.picker({
    title = "Changes in all repositories   ⏎ open   ⇥ stage/unstage",
    finder = function()
      local repos = M.list()
      local status = git_all(repos, { "status", "--porcelain=v1", "-z", "--untracked-files=all" })
      local items = {}
      for _, repo in ipairs(repos) do
        local entries = vim.split(status[repo], "\0", { trimempty = true })
        local i = 1
        while i <= #entries do
          local code, file = entries[i]:match("^(..) (.+)$")
          if code then
            -- `cwd`, `file` and `status` are the fields the built-in git_status
            -- formatter, previewer and stage action expect.
            local item = { cwd = repo, file = file, status = code }
            item.text = vim.fs.basename(repo) .. "/" .. file
            if code:find("[RC]") then -- a rename is followed by the original path
              i = i + 1
              item.rename = entries[i]
            end
            items[#items + 1] = item
          end
          i = i + 1
        end
      end
      return items
    end,
    format = "git_status",
    preview = "git_status",
    win = {
      input = { keys = { ["<Tab>"] = { "git_stage", mode = { "n", "i" } } } },
    },
  })
end

-- Actions on the repository of the current file ---------------------------------------------------

function M.files() Snacks.picker.files({ cwd = M.root() }) end

function M.grep() Snacks.picker.grep({ cwd = M.root() }) end

function M.log() Snacks.picker.git_log({ cwd = M.root() }) end

function M.lazygit() Snacks.lazygit({ cwd = M.root() }) end

--- Neogit for the current file's repository; outside of a repository, pick one first.
function M.neogit()
  local root = M.root()
  if root then
    require("neogit").open({ cwd = root })
  else
    M.repos()
  end
end

--- Side-by-side diff of all uncommitted changes in the current file's repository.
function M.diffview()
  local root = M.root()
  if root then
    vim.cmd.DiffviewOpen("-C" .. root)
  else
    vim.notify("The current file is not inside a git repository", vim.log.levels.WARN)
  end
end

return M
