# Working on this repository

Dotfiles for macOS (Intel and Apple Silicon): Neovim as the IDE, Ghostty, zsh, command-line
tools from mise. `README.md` is the reference for the person using the setup. This file is
what an agent needs on top of it. Read the README sections "Repository layout" and
"How to change things" before editing.

## Commands

| Command | What it does |
| --- | --- |
| `test/run` | All checks: Lua formatting, shell lint, a start without messages, every key typed into a real Neovim. Run it after every change to `nvim/`, `test/` or `install.sh`. |
| `test/run code` | Only `test/code_spec.lua`; any spec name works. Skips the lint steps. |
| `test/nv` | Neovim with this configuration in a sandbox, for trying something by hand or with `--headless`. |
| `HOME="$(mktemp -d)" ./install.sh links` | Checks the link step without touching the real home directory. |

The sandbox is `~/.cache/dotfiles-test` (override with `DOTFILES_TEST_HOME`). The first
`test/run` installs plugins and language tools into it and takes a few minutes; later runs
take about two minutes.

Do not test against the real editor: `~/.config/nvim` is a symlink to `nvim/` here, so every
edit is live for the next Neovim start, and the user's sessions and history are theirs.
After a change, tell the user that a running Neovim picks it up with `:restart`.

## Where things go

- A key: `nvim/lua/config/keymaps.lua`, nowhere else.
- A plugin and its settings: `nvim/lua/config/plugins.lua`.
- Anything per language (parser, language server, formatter, file type): the five tables in
  `nvim/lua/config/languages.lua`.
- A command-line tool: `mise/config.toml`. Not Homebrew: it has no prebuilt packages for Intel
  Macs. Some tools have no Intel build in mise either; run `mise install` before promising one.
- Another program's configuration: its own directory plus one line in `LINKS` in `install.sh`.

No absolute paths, no `/usr/local`, no `/opt/homebrew`: the same files run on both architectures.

Prefer what Neovim 0.12 has built in (`vim.pack`, `vim.lsp.config`) and the defaults of
popular, free plugins. Before adding a plugin, check that it still is free and needs no
account or licence key. Write a setting down only when it differs from the default, with a
comment that says why.

## Keys

The layout is strict; keep it that way when adding a key.

- Every kind of thing has one menu: `<Space>f` find, `<Space>e` files, `<Space>b` buffers,
  `<Space>w` windows, `<Space>t` tabs, `<Space>c` code, `<Space>g` git, `<Space>a` AI,
  `<Space>u` utilities. No key sits directly under `<Space>`.
- An action has one key. Do not add a second way to do the same thing; the only exceptions are
  the prefix-less shortcuts listed in the README, each of which repeats one menu key.
- The same letter means the same thing in every menu that has the action: `n` next,
  `p` previous, the menu key twice for the last used one, `c` close, `o` close all others,
  `N` new. Lower case is the workspace, upper case the current repository (`ff` / `fF`).
- A group of related actions is a sub-menu with a mnemonic letter, not a symbol and not a Vim
  abbreviation: `gl` lines, `wg` go to a window, `wm` move it, `ws` split, `wr` resize,
  `cg` go to code, `cs` symbols, `ce` errors, `gc` git changes, `gb` blame, `as` send to
  Claude, `ad` its diff, `us` switches. Directions are `t` top, `b` bottom, `l` left, `r` right;
  scopes are `f` file, `w` workspace.
- Next and previous are always `n` and `p` inside the menu of the thing (`cen`, `gcn`, `bn`).
  There are no `]` / `[` keys.
- Menus for actions that are repeated stay open after the key: resizing (`wr`), stepping through
  errors (`ce`) and git changes (`gc`). Build them with `sticky()` in `keymaps.lua`. It reads
  the next key itself and passes a key it does not know on to Neovim unchanged. Do not use
  which-key's loop mode for this: it re-types the menu prefix in front of an unknown key, which
  then runs as plain commands and edits the text.
- Text is edited with a verb and then what it applies to: `s` select, `c` copy, `r` replace,
  `d` delete, `p` paste. The verb twice is the line, the capital verb reaches to the end of the
  line. What it applies to is one key, without Vim's `i`: `w` the word, `(` `[` `{` `"` `'`
  `` ` `` the text inside, `p` the paragraph (`sw`, `c(`, `dp`).
- These letters are the user's choice and differ from Vim (`c` is Vim's `y`, `r` is Vim's `c`,
  `s` is Vim's `v`, `dw` deletes the whole word); do not "fix" them back. Vim's `v`, `V` and `y`
  are left working on purpose, because plugin windows such as Neogit and the file tree use
  `s`, `c`, `r`, `d`, `p` for their own actions. This is the one place where a second way is kept.
- A new key after a verb is an operator-pending mapping and can collide with a plugin's longer
  key (matchit's `[%` made `d[` wait). Every row of the README table has a case in
  `test/text_spec.lua`; add the row there first.
- `g` only moves the cursor or the screen. Nothing that needs a language server, git or a
  buffer list goes there. Lines are in the sub-menu `gl` (`glf` first, `gll` last line of the
  file, `glb` begin, `gle` end of the line). `t` and `b` scroll towards the top and the bottom of
  the file, lower case half a page and upper case a page (`gt` `gb` `gT` `gB`; Ctrl-u, Ctrl-d,
  Ctrl-b, Ctrl-f are their shortcuts). `gc` scrolls the line of the cursor to the centre
  of the screen. There is no `z` menu.
- `m` is only for surrounding with brackets and quotes (`ms` `md` `mr`).
- Copy, delete and paste use the system clipboard (`clipboard = "unnamedplus"`); there are no
  separate clipboard keys.
- A plugin window keeps the keys of its plugin, except where the same action exists in another
  window: then both get one key (Option-h shows / hides ignored files in the file tree and in
  every search window). Such a key is part of the plugin's settings in `plugins.lua`, the only
  place besides `keymaps.lua` where a key is set. In the README, Alt is written as `Option`:
  the user's keyboard is a Mac.
- Every mapping has a `desc`; it is the text in the popup.
- Do not use which-key's `proxy` option: it once turned `<Space>wc` into the change operator.
  Map each key explicitly.
- A key works only when it is named: by a mapping in `keymaps.lua`, by a plugin, or in the
  list `kept` at the end of `keymaps.lua`, which leaves a key of Neovim as it is. Everything
  else is switched off there once startup is over, in normal mode, on a selection and after a
  verb: Neovim's own mappings (noted in `init.lua` before plugins load) are deleted, every
  remaining letter, symbol and Ctrl combination is mapped to nothing, and so is every key that
  the menus `g` and `m` do not have. So a built-in key that the layout replaces needs no line of its own,
  and a key of Neovim that the user wants back is one more entry in `kept`. Do not add to
  `kept` on your own: which keys of Neovim stay is the user's decision.
- A switched-off key is mapped to an empty function with the description `which_key_ignore`,
  not to `<Nop>`: which-key lists `<Nop>` keys in its popups and opens a popup of its own for
  some of them. After a verb it is mapped to `<Esc>`, which cancels the verb.
- Insert mode, the command line, the terminal, the keys with a name (arrows, Enter, Tab, ...)
  and the buffer-local keys of plugin windows are not touched.
- The layout is this project's own. Helix was the example for it, but its name does not go
  into code or configuration: no identifier, file name or option value (which-key's preset of
  that name is written out as plain settings in `plugins.lua`). A comment or a link may
  mention it where that helps.

## Tests

Tests are Lua files `test/*_spec.lua`, run by mini.test (part of mini.nvim, already a plugin
of the configuration) in its `describe` / `it` style. Each case is a sentence in three parts:

```lua
describe("Given three open files a, b, c with a on screen", function()         -- GIVEN
  before_each(function() h.given_files({ "a.lua", "b.lua", "c.lua" }) end)
  after_each(child.stop)

  it("when <Space>bn is typed, then b is on screen", function()
    type_keys("<Space>bn")                                                     -- WHEN
    eq(h.buffer(), "b.lua")                                                    -- THEN
  end)
end)
```

- GIVEN is a `describe` with a `before_each` that calls `h.given_files` or
  `h.given_repositories` from `test/helpers.lua`. Both start a fresh Neovim with the real
  configuration in an empty directory, so cases never depend on each other.
- WHEN types keys with `child.type_keys`, the way a person does. Do not call the mapped
  function directly: the mapping, the popup and the timeouts are what is being tested.
- The preparation of a case must not type a key that is switched off (`G`, `$`, `x`,
  `Ctrl-w`): it would silently do nothing. Use `h.cursor(row, column)`, `h.change_here()` or
  `child.cmd`.
- THEN asks the editor for a fact (`h.buffer()`, `h.line(6)`, `child.fn.winnr("$")`) and
  compares with `eq`. For anything that happens a moment later (a picker, a language server,
  git) use `h.wait("<lua expression>")` instead of a fixed pause.
- Each menu has one case typed with `h.type_slowly`, which lets the popup open between keys.
  Fast and slow typing take different paths through which-key, and bugs have hidden in one of them.
- One spec per area: `buffers_windows_tabs`, `text` (the verbs, `g`, `m`), `code`, `git`, `menus`
  (the `<Space>` menu as a whole, utilities, the keys that are switched off, and README against
  the real keys). `menus_spec.lua` lists, per mode, every key that does something; a key that
  is added, kept or removed changes that list.
- The Neovim under test gets an in-memory clipboard (`test/clipboard.lua`), so a test run never
  overwrites what the user has copied. Keep it that way.
- Test files are formatted with `test/.stylua.toml` (wider lines, so a sentence stays on one line).

When a key is added, moved or removed: change `keymaps.lua`, the case in the matching spec
and the row in `README.md`, then run `test/run`. `menus_spec.lua` fails when the README
names a `<Space>` key that does not exist or misses one that does.

What the tests cannot see: colours and layout on a real screen, the Claude Code window, the
database client against a real database, `./install.sh packages`. Say so when a change
touches one of these, instead of reporting it as verified.

## Documentation

- English, in `README.md`; comments in the code say why, not what.
- The README describes how things are now. No "previously", "used to", "moved from", no
  before/after tables.
- Examples use neutral names (`my-feature`, `api-service`, `web-app`, `shared-lib`). Never the
  name of a real project, employer or person.
- When a heading changes, update the Contents list at the top and every link to it.
- A change that the user would notice is not finished until its README row is updated.

## Git

Commit only when asked. A plugin change is committed together with `nvim/nvim-pack-lock.json`.
