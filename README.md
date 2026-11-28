# dotfiles

A development environment for macOS (Intel and Apple Silicon) built around Neovim:
Neovim as the IDE, Ghostty as the terminal, zsh with a small set of command-line tools.
One repository, one install script, every setting in a file you can read top to bottom.

## Contents

- [Install](#install): one script, three repeatable steps
- [Repository layout](#repository-layout): which file holds what
- [How to change things](#how-to-change-things): add a tool, a plugin, a language, a key
- [Neovim](#neovim): what the editor is made of
  - [Plugins](#plugins)
  - [Languages](#languages): language servers and formatters
- [Working in Neovim](#working-in-neovim): the keys, by task
  - [Find](#find)
  - [Files](#files)
  - [Buffers, windows, tabs](#buffers-windows-tabs)
  - [Move and type](#move-and-type)
  - [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste)
  - [Find in the text](#find-in-the-text)
  - [Go to](#go-to)
  - [Surround](#surround)
  - [Code](#code)
  - [Git](#git)
  - [Many repositories](#many-repositories)
  - [Claude Code](#claude-code)
  - [Utilities](#utilities)
  - [Databases](#databases)
- [Testing](#testing): check the configuration after a change
- [Shell](#shell): zsh, the prompt, command-line tools
- [Terminal](#terminal): Ghostty
- [Troubleshooting](#troubleshooting)

## Install

Requirements: macOS (Intel or Apple Silicon) and [Homebrew](https://brew.sh).

```sh
git clone <this repository> ~/dotfiles   # any location works
cd ~/dotfiles
./install.sh
```

`install.sh` runs three steps. Each can be run alone and all are safe to repeat:

| Step | Command | What it does |
| --- | --- | --- |
| links | `./install.sh links` | Symlinks each config to where its program looks for it. An existing file is moved to `<name>.backup-<timestamp>`, never deleted. |
| packages | `./install.sh packages` | Installs the `Brewfile` (mise, Ghostty, two zsh plugins), the JetBrainsMono Nerd Font if missing, then every tool in `mise/config.toml`. |
| nvim | `./install.sh nvim` | Starts Neovim headless to download plugins, syntax parsers and language tools. |

The configs are symlinks, so editing a file in this repository changes the live
configuration; a running Neovim picks it up with `:restart`.

Command-line tools, Neovim included, come from [mise](https://mise.jdx.dev), which has
prebuilt binaries for both architectures. Homebrew is used only for mise itself, the Ghostty
app, the font and the zsh plugins: it no longer has prebuilt packages for Intel Macs.

## Repository layout

```
install.sh                 the installer; the LINKS table at its top maps repo paths to targets
Brewfile                   Homebrew packages: mise, Ghostty, zsh plugins
mise/config.toml           -> ~/.config/mise/config.toml: Neovim, CLI tools, language runtimes
nvim/                      -> ~/.config/nvim
  init.lua                 entry point: loads the four files below, in order
  lua/config/options.lua   editor behaviour (plain Neovim options)
  lua/config/plugins.lua   the plugin list and each plugin's settings
  lua/config/languages.lua parsers, language servers, formatters, file types (five tables)
  lua/config/keymaps.lua   every key binding
  lua/config/workspace.lua multi-repository support (used by keymaps.lua)
  queries/                 additions to syntax queries (Go templates)
  after/ftplugin/          settings for single file types (Go templates)
  nvim-pack-lock.json      exact plugin versions, written by Neovim; commit it
ghostty/config.ghostty     -> ~/.config/ghostty
zsh/zshrc                  -> ~/.zshrc
starship/starship.toml     -> ~/.config/starship.toml
test/                      checks for the Neovim configuration; see Testing
  run                      the one command: lint, start, every key
  nv                       Neovim with this configuration in a sandbox
  *_spec.lua               the cases, as given / when / then
  helpers.lua              what the cases share
CLAUDE.md                  instructions for coding agents that change this repository
```

## How to change things

| I want to… | Do this |
| --- | --- |
| Manage another program's config | Create `<program>/` in the repo, put the config in it, add one line to `LINKS` in `install.sh`, run `./install.sh links`. |
| Install another command-line tool | Add a line to `mise/config.toml`, run `mise install`. Find names with `mise registry`. |
| Upgrade the command-line tools | `mise upgrade` moves every `latest` tool to its newest release. |
| Add a Neovim plugin | Add a line to the `vim.pack.add` list in `plugins.lua` and its `setup()` call below the list. Restart Neovim; missing plugins are downloaded on start. |
| Update plugins | `<Space>uu` (or `:lua vim.pack.update()`), review the list, `:write` to apply. Commit `nvim-pack-lock.json`. |
| Remove a plugin | Delete its line and `setup()` call, restart, then `:lua vim.pack.del({ "plugin-name" })`. |
| Support another language | In `languages.lua` add the parser (table 1), the language server (table 2), its Mason package and formatter (table 3), the formatter per filetype (table 4) and, if Neovim does not recognise the files, the file type (table 5). Restart Neovim. |
| Add or change a key | Edit `keymaps.lua`, in the menu the action belongs to. Give every mapping a `desc`; that text is what the popup shows. Add its case to `test/*_spec.lua`, run `test/run`. |
| Get a key of Neovim back | Add it to `kept` at the end of `keymaps.lua`, to the lists in `test/menus_spec.lua` and to a table in this document, run `test/run`. |
| Change editor behaviour | Edit `options.lua`. |
| Change the colour scheme | `flavour` in `plugins.lua` and `theme` in `ghostty/config.ghostty`. |
| Keep a secret or machine-specific shell setting | Put it in `~/.zshrc.local` (not in the repo; sourced by `zshrc`). |

## Neovim

Neovim 0.12 or newer is required: the configuration uses the built-in plugin manager
(`vim.pack`) and the built-in LSP client (`vim.lsp.config` / `vim.lsp.enable`).

### Plugins

| Plugin | Role |
| --- | --- |
| catppuccin | Colour scheme (Mocha), matching Ghostty. |
| mini.nvim | Icons, statusline, auto-pairs, surround (`ms` `md` `mr`), extra text objects, label jump (`gw`). |
| which-key.nvim | The popup that lists available keys after a prefix. |
| snacks.nvim | Pickers (files, grep, buffers, jumplist, symbols, …), terminal, notifications. |
| nvim-tree.lua | File tree sidebar with git status per repository. Press `g?` in the tree for its keys. |
| oil.nvim | Edit a directory as text: rename, move, delete files by editing lines, then `:w`. |
| gitsigns.nvim | Change markers in the gutter, hunk stage/undo, blame. |
| neogit | Git status, staging, commit, branch, rebase, push/pull. |
| diffview.nvim | Side-by-side diff of a repository and file history. |
| nvim-treesitter | Downloads syntax parsers. |
| nvim-lspconfig | Default settings for language servers. |
| mason.nvim, mason-tool-installer | Download language servers and formatters into Neovim's data directory. |
| SchemaStore.nvim | Schemas for JSON and YAML files. |
| blink.cmp | Completion menu and signature help. |
| conform.nvim | Formatting, on save and on demand. |
| claudecode.nvim | Claude Code in a split, connected to the editor. |
| vim-dadbod, -ui, -completion | Database client. |
| render-markdown.nvim | Renders Markdown inside the buffer. |

### Languages

| Language | Language server | Formatter on save |
| --- | --- | --- |
| Go | gopls, golangci-lint | goimports |
| TypeScript, JavaScript | vtsls, eslint | prettier |
| Terraform | terraform-ls | terraform fmt (needs `terraform` on PATH, e.g. from the project's `mise.toml`) |
| Dockerfile | dockerfile-language-server | – |
| Helm | helm-ls | – |
| YAML, JSON | yaml-language-server, json-lsp (schemas from SchemaStore) | prettier |
| Bash | bash-language-server (with shellcheck) | shfmt |
| Protobuf | buf (language server and linter) | buf format |
| Go templates: `.tmpl`, `.gotmpl`, `.gohtml` | gopls | – |
| Markdown | marksman | prettier |
| Lua | lua-language-server | stylua |

In a Go template the text around the template actions is highlighted as the language the
file name announces: `config.yaml.tmpl` as YAML, `page.html.tmpl` as HTML, `Dockerfile.tmpl`
as a Dockerfile.

Formatting on save changes only the filetypes listed in table 4 of `languages.lua`.
Prettier runs only inside a project that has a prettier config (a `.prettierrc*` file or a
`prettier` key in `package.json`); elsewhere those files are left as they are.
`<Space>usf` switches format-on-save off and on; `<Space>cf` formats on demand.

## Working in Neovim

Press a prefix and wait a moment: a popup lists what can follow. Every kind of thing has
one menu, and an action has one key.

Only the keys in this document work. Neovim itself gives a meaning to almost every key; here
every other letter, symbol and Ctrl combination does nothing (`x`, `J`, `G`, `$`, `zz`, `ZZ`,
`Ctrl-w`, marks, macros, registers), and so does `g` or `m` with a key that its menu does not
have. Three things
are left as Neovim has them: everything while typing text or a command, the keys with their
name printed on them (arrows, Home, End, Page Up, Page Down, Enter, Tab, Backspace, Delete),
and the mouse. The windows of plugins (file tree, Neogit, a search) keep the keys of their plugin.

| Prefix | Menu | Section |
| --- | --- | --- |
| `<Space>f` | Find: a file, text, a command, a help page | [Find](#find) |
| `<Space>e` | Files: the tree, a directory as text | [Files](#files) |
| `<Space>b` | Buffers | [Buffers, windows, tabs](#buffers-windows-tabs) |
| `<Space>w` | Windows | [Buffers, windows, tabs](#buffers-windows-tabs) |
| `<Space>t` | Tabs | [Buffers, windows, tabs](#buffers-windows-tabs) |
| `<Space>c` | Code: language server, formatting, comments | [Code](#code) |
| `<Space>g` | Git | [Git](#git), [Many repositories](#many-repositories) |
| `<Space>a` | AI: Claude Code | [Claude Code](#claude-code) |
| `<Space>u` | Utilities: terminal, database client, on/off switches | [Utilities](#utilities), [Databases](#databases) |
| `h` `j` `k` `l`, `i` | Move the cursor, type | [Move and type](#move-and-type) |
| `s` | Select text | [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste) |
| `c` | Copy text | [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste) |
| `r` | Replace text | [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste) |
| `d` | Delete text | [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste) |
| `p` | Paste text | [Select, copy, replace, delete, paste](#select-copy-replace-delete-paste) |
| `f` | Find in the text | [Find in the text](#find-in-the-text) |
| `g` | Go to a place in the text or on the screen | [Go to](#go-to) |
| `m` | Surround text with brackets or quotes | [Surround](#surround) |

### Find

Lower case looks through the whole workspace, upper case only through the repository of the
current file.

| Key | Action |
| --- | --- |
| `<Space>ff` / `<Space>fF` | Find a file: workspace / current repository |
| `<Space>ft` / `<Space>fT` | Find text: workspace / current repository |
| `<Space>fw` | Find the word under the cursor (or the selection) |
| `<Space>fj` | Find a place in the jump list |
| `<Space>fc` | Find a command |
| `<Space>fh` | Find a help page. In a help page `Ctrl-]` follows the link under the cursor, `Ctrl-o` goes back |
| `<Space>fl` | The last search again |

Inside an open search. `Option` is the left Option key (⌥); on other keyboards it is Alt.

| Key | Action |
| --- | --- |
| `Option-h` | Show / hide the files that `.gitignore` hides (build output, `.env`, `node_modules`) |
| `Option-p` | Show / hide the preview |
| `Option-m` | Make the search window as large as the screen, and back |
| `Enter` | Open the entry; `Esc` twice closes the search |

### Files

| Key | Action |
| --- | --- |
| `<Space>et` | File tree sidebar |
| `<Space>ed` or `-` | The directory of the current file as text: rename, move and delete files by editing lines, then `:w` |

In the file tree `Option-h` shows / hides the files that `.gitignore` hides, as in a search;
`g?` lists all keys of the tree.

### Buffers, windows, tabs

A *buffer* is an open file, a *window* is a pane that shows a buffer, a *tab* is a whole
layout of windows. The same letter does the same thing in all three menus: `n` next,
`p` previous, the menu key twice for the last used one, `c` close, `o` close all others,
`N` new.

| Buffers | Action |
| --- | --- |
| `<Space>bn` | Next buffer |
| `<Space>bp` | Previous buffer |
| `<Space>bb` | Last used buffer |
| `<Space>bc` | Close the buffer; the window stays open. On a help, Neogit or other special window: close that window |
| `<Space>bo` | Close all other buffers |
| `<Space>bN` | New empty buffer |
| `<Space>bl` | List of open buffers. In the list: `Enter` go to it, `Ctrl-x` close it, `Tab` mark several, `Ctrl-a` mark all |
| `<Space>bm` | Last modified buffer |

In the window menu, three sub-menus share the letters `t` top, `b` bottom, `l` left, `r` right.

| Windows | Action |
| --- | --- |
| `<Space>wn` | Next window |
| `<Space>wp` | Previous window |
| `<Space>ww` | Last used window |
| `<Space>wc` | Close the window |
| `<Space>wo` | Close all other windows |
| `<Space>wN` | New window with an empty buffer, on the right |
| `<Space>wt` | Move the window to a new tab |
| `<Space>wgt` or `Ctrl-k` | Go to the window above |
| `<Space>wgb` or `Ctrl-j` | Go to the window below |
| `<Space>wgl` or `Ctrl-h` | Go to the window on the left |
| `<Space>wgr` or `Ctrl-l` | Go to the window on the right |
| `<Space>wmt` | Move the window to the top |
| `<Space>wmb` | Move the window to the bottom |
| `<Space>wml` | Move the window to the far left |
| `<Space>wmr` | Move the window to the far right |
| `<Space>wsr` | Split: the same file in a second window on the right |
| `<Space>wsb` | Split: the same file in a second window below |
| `<Space>wrw` | Resize: 5 columns wider |
| `<Space>wrn` | Resize: 5 columns narrower |
| `<Space>wrt` | Resize: 3 lines taller |
| `<Space>wrs` | Resize: 3 lines shorter |
| `<Space>wre` | Resize: all windows equal |
| `<Space>wrf` | Resize: full screen; again to restore |

After `<Space>wrw`, `wrn`, `wrt` or `wrs` the resize menu stays open: `w` `n` `t` `s` go on
resizing without the prefix. `Esc` closes it; any other key closes it and does what it always does.

| Tabs | Action |
| --- | --- |
| `<Space>tn` | Next tab |
| `<Space>tp` | Previous tab |
| `<Space>tt` | Last used tab |
| `<Space>tc` | Close the tab |
| `<Space>to` | Close all other tabs |
| `<Space>tN` | New tab |

### Move and type

| Key | Action |
| --- | --- |
| `h` `j` `k` `l` | Left, down, up, right |
| `w` / `b` / `e` | Next word / previous word / end of the word |
| `i` / `a` | Type before / after the cursor |
| `I` / `A` | Type at the begin / end of the line |
| `o` / `O` | Type on a new line below / above |
| `Esc` | Stop typing |
| `:` | Command line: `:w` saves the file, `:q` closes the window |
| `5j` | A number before a key repeats it: five lines down |

### Select, copy, replace, delete, paste

A verb and then what it applies to: `s` select, `c` copy, `r` replace
(remove it and start typing), `d` delete. What it applies to can also be a key that moves the
cursor: `dj` deletes this line and the one below, `cb` copies back to the start of the word.

| What | Select | Copy | Replace | Delete |
| --- | --- | --- | --- | --- |
| The word | `sw` | `cw` | `rw` | `dw` |
| The word and the space after it | `saw` | `caw` | `raw` | `daw` |
| The line | `ss` | `cc` | `rr` | `dd` |
| From the cursor to the end of the line | `S` | `C` | `R` | `D` |
| The text inside `( )` | `s(` | `c(` | `r(` | `d(` |
| The text inside `[ ]` | `s[` | `c[` | `r[` | `d[` |
| The text inside `{ }` | `s{` | `c{` | `r{` | `d{` |
| The text inside `" "` | `s"` | `c"` | `r"` | `d"` |
| The text inside `' '` | `s'` | `c'` | `r'` | `d'` |
| The text inside `` ` ` `` | `` s` `` | `` c` `` | `` r` `` | `` d` `` |
| The brackets or quotes too | `sa(` `sa"` | `ca(` `ca"` | `ra(` `ra"` | `da(` `da"` |
| The paragraph | `sp` | `cp` | `rp` | `dp` |
| The arguments of a function call | `sif` | `cif` | `rif` | `dif` |
| The whole function call | `saf` | `caf` | `raf` | `daf` |
| One argument | `sia` | `cia` | `ria` | `dia` |
| From the cursor to the end of the word | `se` | `ce` | `re` | `de` |
| From the cursor to the last line of the file | `sgll` | `cgll` | `rgll` | `dgll` |
| From the cursor up to the next `)` | `sf)` | `cf)` | `rf)` | `df)` |
| Several lines | `3ss` | `3cc` | `3rr` | `3dd` |

| Key | Action |
| --- | --- |
| `p` / `P` | Paste after / before the cursor |
| `3p` | Paste three times |
| `p` on a selection | Paste in place of the selection |
| `s` on a selection | Extend the selection to whole lines |
| `c` / `r` / `d` on a selection | Copy / replace / delete the selection |
| `Ctrl-v` | Select a column |
| `u` / `Ctrl-r` | Undo / redo |
| `.` | Repeat the last change |

Copying, deleting and pasting use the system clipboard: what `c` copies can be pasted in
any other program, and `p` pastes what was copied there.

Some plugin windows use these letters for their own actions: in Neogit `s` stages and
`c` commits; in the file tree `c` `p` `r` `d` copy, paste, rename and delete files. To select
and copy text there, use `v` / `V` and `y`, the keys Neovim itself has for it.

### Find in the text

| Key | Action |
| --- | --- |
| `f` + char / `F` + char | Go to the next / previous such character in the line; `;` and `,` repeat |
| `/` + text | Search in the file; `n` / `N` next / previous match, `Esc` clears the highlight |
| `*` | Search the word under the cursor |

### Go to

The `g` menu only moves the cursor or the screen.

| Key | Action |
| --- | --- |
| `glf` / `gll` | First / last line of the file; `42glf` goes to line 42 |
| `glb` / `gle` | Begin / end of the line |
| `gli` | After the indent: the first character of the line |
| `gt` or `Ctrl-u` | Scroll half a page up |
| `gb` or `Ctrl-d` | Scroll half a page down |
| `gT` or `Ctrl-b` | Scroll a page up |
| `gB` or `Ctrl-f` | Scroll a page down |
| `gc` | Scroll so that the line of the cursor is in the centre of the screen |
| `gm` | Matching bracket |
| `g.` | Last modification |
| `gw` | Label every visible word; type the label to jump there |
| `Ctrl-o` / `Ctrl-i` | Back / forward through the places the cursor jumped from |

### Surround

| Key | Action |
| --- | --- |
| `msw"` | Put the word in `" "`; any object and any bracket or quote work the same way, e.g. `ms(]` |
| `ms"` on a selection | Put the selection in `" "` |
| `md"` | Remove the `" "` around the cursor |
| `mr"'` | Change the `" "` around the cursor to `' '` |

### Code

| Key | Action |
| --- | --- |
| `<Space>cgd` | Go to the definition |
| `<Space>cgD` | Go to the declaration |
| `<Space>cgt` | Go to the type definition |
| `<Space>cgi` | Go to the implementation |
| `<Space>cgu` | Go to the usages |
| `<Space>cd` | Documentation for the symbol |
| `<Space>cr` | Rename the symbol |
| `<Space>ca` | Code action |
| `<Space>cl` | Run code lens |
| `<Space>csf` | Symbols of the file |
| `<Space>csw` | Symbols of the workspace |
| `<Space>cef` | Errors and warnings of the file |
| `<Space>cew` | Errors and warnings of the workspace |
| `<Space>cen` | Next error or warning |
| `<Space>cep` | Previous error or warning |
| `<Space>cf` | Format the file or the selection |
| `<Space>cc` or `Ctrl-c` | Toggle comment on the line or the selection; `3<Space>cc` on three lines |
| `Ctrl-n` `Ctrl-p` `Ctrl-y` `Ctrl-e` | Completion menu while typing: next, previous, accept, close |

After `<Space>cen` or `<Space>cep` the menu stays open: `n` and `p` step on without the
prefix. `Esc` closes it; any other key closes it and does what it always does.

### Git

Every key acts on the repository of the current file; see [Many repositories](#many-repositories).

| Key | Action |
| --- | --- |
| `<Space>gs` | Status (Neogit): stage, commit, push… |
| `<Space>gr` | Repositories of the workspace |
| `<Space>gl` | Log of commits |
| `<Space>gh` | History of the current file |
| `<Space>gd` | Side-by-side diff of uncommitted changes; again to close it |
| `<Space>gbl` | Blame the line |
| `<Space>gbf` | Blame the file |
| `<Space>gcn` | Next change in the file |
| `<Space>gcp` | Previous change in the file |
| `<Space>gcs` | Stage / unstage the change under the cursor (or the selected lines) |
| `<Space>gcu` | Undo the change under the cursor (or the selected lines) |
| `<Space>gcv` | View the change under the cursor |
| `<Space>gcl` | List of changed files in all repositories |
| `<Space>gz` | Lazygit |

After `<Space>gcn`, `gcp`, `gcs`, `gcu` or `gcv` the menu stays open: `n` `p` `s` `u` `v` work
without the prefix, so `n` `s` `n` `s` stages change after change. `Esc` closes it.

In the Neogit status view (press `?` there for all keys): `s` stage, `u` unstage, `x` discard,
`Tab` expand a file to see its diff, `c` commit, `b` branch, `P` push, `p` pull, `r` rebase,
`Z` stash, `q` close.

### Many repositories

Start `nvim` in a directory that contains several repositories. That directory is the
*workspace*.

```
my-feature/           <- start nvim here
  api-service/.git
  web-app/.git
  shared-lib/.git
```

- **Search spans everything.** `<Space>ff` and `<Space>ft` look through all repositories;
  `<Space>fF` and `<Space>fT` only through the repository of the current file.
- **Git follows the file.** Gutter markers, blame, `<Space>gs` (Neogit), diff and log act on
  the repository that contains the current file.
- **`<Space>gr` lists the repositories**: branch, commits ahead/behind, number of changed
  files. `Enter` opens Neogit there, `Ctrl-f` finds files in it, `Ctrl-g` searches text in it.
- **`<Space>gcl` lists the changed files of all repositories** with a diff preview. `Enter`
  opens the file, `Tab` stages or unstages it.
- **`<Space>et` shows the file tree** with the changes of each repository marked.

Repositories are found up to four directory levels deep (`MAX_DEPTH` in `workspace.lua`).

### Claude Code

Claude Code opens in a split on the right and knows which file is open and what is selected.
An edit it proposes opens as a diff in the editor. Requires the `claude` command on your PATH.

| Key | Action |
| --- | --- |
| `<Space>aa` or `Ctrl-,` | Show / hide Claude Code; `Ctrl-,` also works while typing in it |
| `<Space>af` | Focus the Claude window |
| `<Space>ar` | Resume an earlier conversation |
| `<Space>asf` | Send the current file to Claude |
| `<Space>ass` on a selection | Send the selection to Claude |
| `<Space>ada` | Accept the change Claude proposes |
| `<Space>adr` | Reject the change Claude proposes |

### Utilities

| Key | Action |
| --- | --- |
| `<Space>ut` or `Ctrl-/` | Show / hide the terminal; `Ctrl-/` also works while typing in it |
| `<Space>ud` | Database client |
| `<Space>um` | Messages: the notification history |
| `<Space>ul` | Language tools installed by Mason |
| `<Space>uu` | Update plugins |
| `<Space>usf` | Switch format on save off / on |
| `<Space>usm` | Switch Markdown rendering off / on |

### Databases

`<Space>ud` opens the database drawer. Press `A` to add a connection, for example
`postgresql://user:password@localhost:5432/dbname`. Open a table or write a query in a
buffer and run it with `<Leader>S` (dadbod-ui's own key, local to SQL buffers).
Saved connections live in Neovim's data directory, not in this repository.
The matching command-line client must be installed: `psql` for PostgreSQL
(`brew install libpq && brew link --force libpq`), `mysql` for MySQL, and so on.

## Testing

```sh
test/run           # lint, a clean start, and every key typed into a real Neovim
test/run code      # only test/code_spec.lua
test/nv            # open the configuration in a sandbox, without touching your own editor state
```

The first run installs plugins and language tools into the sandbox `~/.cache/dotfiles-test`
and takes a few minutes. How the tests are written is described in `CLAUDE.md`.

## Shell

`zsh/zshrc` sets up, in this order: Homebrew, history, completion, vi mode, the tools, aliases.

| Tool | What you get |
| --- | --- |
| starship | Prompt with directory, git state and command duration. |
| fzf | `Ctrl-R` history search, `Ctrl-T` insert a file path, `Option-c` change directory. |
| zoxide | `z part-of-name` jumps to a directory you have visited. |
| eza | `ls`, `ll`, `la`, `lt` (tree). |
| bat | `bat file` prints with syntax highlighting. |
| mise | Puts the tools from `mise/config.toml` on PATH; a project's own `mise.toml` overrides versions. |
| zsh-autosuggestions, zsh-syntax-highlighting | Suggestion from history (accept with `→`), coloured command line. |

Aliases: `v` = `nvim`, `lg` = `lazygit`.

The command line uses vi keys: `Esc` enters normal mode, `v` there opens the command in Neovim.

## Terminal

Ghostty uses the built-in Catppuccin Mocha theme and JetBrainsMono Nerd Font. The left
Option key (⌥) works as Alt: where a program's own help says `Alt-x`, `M-x` or `<A-x>`, press
left Option and `x`. The right Option key still types special characters. Useful defaults: `Cmd+D` / `Cmd+Shift+D` split right / down, `Cmd+[` / `Cmd+]`
switch split, `Cmd+Shift+Enter` zoom, `Cmd+Shift+,` reload the config.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| Anything odd in Neovim | `:checkhealth` |
| No completion or diagnostics in a file | `:checkhealth vim.lsp` shows which servers are attached; `<Space>ul` shows whether the server is installed. |
| No syntax colours for a language | Its parser is missing from table 1 in `languages.lua`, or `tree-sitter` is not installed (`mise install`). |
| A plugin update broke something | `git checkout nvim/nvim-pack-lock.json`, then `:lua vim.pack.update(nil, { target = "lockfile" })`. |
| Icons show as boxes | The terminal font is not a Nerd Font; run `./install.sh packages`. |
| `<Space>gr` finds no repositories | `fd` is missing (`mise install`), or the repositories are deeper than `MAX_DEPTH` in `workspace.lua`. |
| A tool is "command not found" | `mise ls` shows what is installed; `mise install` installs what is missing. Open a new terminal afterwards. |
| Start from scratch | Delete `~/.local/share/nvim`, `~/.local/state/nvim`, `~/.cache/nvim`, then `./install.sh nvim`. |
