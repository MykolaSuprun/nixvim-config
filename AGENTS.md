# AGENTS.md

Guidance for AI coding agents (and humans) working in this repository.

## What this is

A personal Neovim configuration built with [nixvim](https://github.com/nix-community/nixvim) and [flake-parts](https://flake.parts). Two profiles share a common base of editing primitives, options, and keymaps:

| Profile | Flake output | Purpose |
|---------|--------------|---------|
| **NixVim** | `.#NixVim` | Full-featured standalone Neovim — LSP, pickers, git, DAP, AI, dbt + Snowflake CLI workflow |
| **CodeVim** | `.#CodeVim` | Lean config for [vscode-neovim](https://github.com/vscode-neovim/vscode-neovim) — editing primitives only, LSP/nav delegated to VSCode |

## Documentation sources

- Official nixvim documentation with configuration and plugin options is available at https://nix-community.github.io/nixvim/index.html
- Some neovim plugins might be not officialy supported by nixvim options but still available on nixpkgs under vimPlugins prefix

## Repository layout

```
flake.nix              # flake-parts entry — defines perSystem packages, apps, checks, docker images
flake.lock             # pinned nixpkgs-unstable + nixvim
shared/                # Modules imported by every profile
  options.nix          # Base vim options, leader keys, clipboard
  editing.nix          # Core editing plugins (treesitter, flash, surround, …)
  plugins.nix          # Shared plugins (gitsigns, grug-far, persistence, …)
  keymaps.nix           # Shared keymaps (diagnostics, git, format, trouble, …)
nixvim-config/         # Full Neovim profile
  default.nix          # Imports list for the profile
  dependencies.nix     # extraPackages + nixvim `dependencies` (lazygit, ripgrep, snowflakeCli, …)
  options.nix          # nixvim-only opts (tabline, OSC 52 clipboard, snacks indent toggle)
  visual.nix           # Colorscheme (catppuccin/base16), bufferline, lualine, which-key base
  lsp.nix              # LSP servers, blink-cmp, nvim-lint, trouble
  plugins.nix          # nixvim-only plugins (snacks, oil, noice, sidekick, codecompanion, dbee, …)
  keymaps.nix          # nixvim-only keymaps + which-key group specs
  dap.nix              # nvim-dap, dap-ui, dap-python, dap-go, OSV
  # SQL ftplugin (Jinja-brace highlighting for dbt models) is an extraFiles
  # entry `ftplugin/sql.lua` inside plugins.nix — there is no ftplugin/ dir.
  # Same pattern for lua/host_tool.lua (OrbStack host-binary resolution),
  # lua/query_result.lua (resize-safe results float) and lua/sql_runner.lua
  # (snow/sqlit query execution) — all extraFiles entries in plugins.nix.
  overseer/            # Overseer task runner config + per-language templates
    overseer.nix         # Registers every *.lua template via readFile
    dbt_tasks.lua        # dbt run/test/compile/build/show/parse/ls/debug + selector variants
    snowflake_tasks.lua  # `snow` CLI: describe/list/connection test + confirm-gated run
                         # (all routed through host_tool — host Mac `snow` on OrbStack)
    airflow_tasks.lua    # Astro CLI + vanilla Airflow fallback
    python_tasks.lua     # pytest, mypy, ruff format, python run
    ruff_check.lua       # Ruff lint + BufWritePost auto-run
    go_tasks.lua         # go build/test/vet/golangci-lint
    lua_tasks.lua
    cc_tasks.lua         # cmake configure/build, ctest, make, bear,
                         # clang-tidy (file), cppcheck (project)
    nix_tasks.lua        # alejandra, statix, deadnix, nix flake check, nix build
codevim-config/        # VSCode-embedded profile
  default.nix lsp.nix plugins.nix keymaps.nix dependencies.nix
docker/                # Helper scripts for docker build/load/run/export/push
KEYBINDS.md            # Reference for non-which-key binds (insert mode, function keys, plugin-internal)
README.md             # User-facing docs
```

## Build, run, validate

```bash
# Validate the whole flake (runs nixvim's test derivation for both profiles)
nix flake check

# Build a single profile
nix build .#NixVim
nix build .#CodeVim

# Build nixvim's own test derivation for the NixVim profile specifically
nix build .#checks.x86_64-linux.NixVim

# Headless tests (keymaps, overseer templates, dap, render-markdown, AI stack).
# Builds .#NixVim then runs all four suites; exits non-zero on failure:
#   1. tests/headless-smoke.lua — targeted behaviour, incl. the real-load
#      assertion for codecompanion's history extension and the single-copy
#      guard (exactly one codecompanion.nvim on packpath, setup() from it).
#   2. tests/plugin-sweep.lua   — broad/shallow plugin-load + keymap-existence
#      gate, <leader>a*/<leader>h* ownership, and keymap ownership against
#      Neovim defaults (no bare gr, {/} untouched, visual S = surround, …).
#      ⚠️ require()-only: a plugin-load gate, NOT proof of a clean startup.
#   3. tests/host-tool.lua — native/OrbStack resolution, explicit binary overrides,
#      and cancellation before arbitrary SQL execution.
#   4. tests/post-startup.lua — runs after the REAL VimEnter: options plugins
#      only apply there (mouse, noice), every `<cmd>X` a keymap calls exists,
#      clean :messages. Its output uses io.stdout (print() is swallowed then).
# A suite that dies on a Lua error exits via the trailing `-c "cquit 2"`
# instead of leaving headless nvim hanging at a prompt.
tests/run.sh

# Run a profile without installing
nix run .#NixVim
nix run .            # default app is nixvim-wrapper
```

Pre-commit expectations:

- **Format with alejandra**: `alejandra .` (nix files) / `stylua` (lua files) before committing.
- **Lint**: `statix check .` and `deadnix .` will surface issues; both are wired as overseer templates.
- Do **not** commit the `result` symlink — it is gitignored.

## Conventions

### Leader keys
- `mapleader` = `<Space>`
- `maplocalleader` = `\`

### `<leader>` group map (nixvim-config)

The `which-key` spec lives in `nixvim-config/keymaps.nix` (nixvim-specific groups) and `shared/keymaps.nix` (shared groups). The full map:

| Prefix | Group | File |
|--------|-------|------|
| `<leader><leader>` | smart find files | keymaps.nix |
| `<leader>f` | find | keymaps.nix |
| `<leader>s` | search (grep) | keymaps.nix |
| `<leader>g` | git | shared/keymaps.nix |
| `<leader>gh` | hunk | shared/keymaps.nix |
| `<leader>gl` | line | shared/keymaps.nix |
| `<leader>c` | code (`ca` code action, `cr` rename, `cR` rename file, `cs` aerial, `ch` clangd header switch) | shared/keymaps.nix + keymaps.nix |
| `<leader>cf` | format | shared/keymaps.nix |
| `<leader>ct` | treesitter | shared/keymaps.nix |
| `<leader>b` | buffer (`bd` delete, `bo` delete others — Snacks.bufdelete) | keymaps.nix |
| `<leader>r` | find and replace | shared/keymaps.nix |
| `<leader>x` | trouble | shared/keymaps.nix |
| `<leader>q` | session | shared/keymaps.nix |
| `<leader>u` | ui — Snacks.toggle maps with live state: `ui` indent, `uD` dim, `uz` zen, `ud` diagnostics, `uI` inlay hints, `uf` format-on-save, `uth` treesitter highlight; `uC` colorschemes, `uN` no-neck-pain | keymaps.nix |
| `<leader>uh` | hardtime (`uht` toggle, `uhr` report) | keymaps.nix |
| `<leader>um` | markdown | keymaps.nix |
| `<leader>ut` | treesitter | keymaps.nix |
| `<leader>t` | tabs | keymaps.nix |
| `<leader>T` | test (neotest) | keymaps.nix |
| `<leader><tab>` | agents (sidekick CLI) | keymaps.nix |
| `<leader>a` | AI chat (codecompanion — `aa` chat, `aA` palette, `av` add selection, `ai` inline, `ar` review, `as` sessions, `ac` gen cmd) | keymaps.nix |
| `<leader>h` | Agent integration mappings. Legacy Herdr uses this group in its own panes, with `<leader>hh` available on a conflict. | keymaps.nix |
| `<S-Space>` | window picker | keymaps.nix |
| `<leader>N` | nix-develop | keymaps.nix |
| `<leader>Q` | database (dbee + Snowflake: dynamic results float via sql_runner; overseer templates) | keymaps.nix |
| `<leader>Qs` | sqlit (run line/selection/buffer, open TUI) | keymaps.nix |
| `<leader>X` | betterTerm send-to-terminal | keymaps.nix |
| `<leader>d` | debug (DAP) | keymaps.nix |
| `<leader>H` | harpoon | keymaps.nix |
| `<leader>w` | window-picker (single-key, no sub-keys) | keymaps.nix |
| `<leader>W` | window swap (vim-windowswap: mark, then swap) | keymaps.nix |
| `<leader>n` | notifications history (single-key) | shared/keymaps.nix |

`<leader>O` is shared: pressing it alone opens Obsidian; `O<sub>` runs overseer
commands (Ot/Or/Oa/Oo/Oc/Os/Ow). See the overseer notes below.

### Non-`<leader>` keys (documented in KEYBINDS.md)
- `gd/gD/gI/gy` + `grr`/`gri` — LSP navigation via Snacks picker. **No bare `gr`**: it
  is the prefix of Neovim's built-in `grn` (rename) / `gra` (code action) /
  `grr` / `gri` / `grt`; mapping it delayed every `gr` by `timeoutlen`.
- `[d/]d` (Neovim built-ins) / `[e/]e` — diagnostic navigation; the float opens via
  `diagnostic.settings.jump.on_jump` (shared/options.nix — `jump.float` is deprecated in 0.12)
- `[h/]h` — git hunk navigation (`Gitsigns nav_hunk`)
- `[T/]T` — neotest failed-test navigation
- `[o/]o` — Aerial symbol navigation (`{`/`}` stay paragraph motions; `[s/]s` are spelling)
- Treesitter textobjects (shared/editing.nix): `af/if` function, `ac/ic` class,
  `aa/ia` parameter; `]f/[f` function, `]k/[k` class (`]c/[c` are diff hunks).
  Incremental selection is Neovim 0.12's built-in visual `an`/`in`.
- `<S-h>/<S-l>` — bufferline tab cycling
- `<C-w>h/j/k/l` — standard Neovim window navigation (no leader mapping)
- `<C-\>` — snacks.terminal toggle (normal mode only; use `<S-Esc>` in terminal mode to exit)
- `<C-/>` / `<C-_>` — snacks.terminal float toggle (`<C-_>` is what many terminals send for `<C-/>`)
- `<F5>/<F10>/<F11>/<F12>` — DAP continue/over/into/out

### Lazy loading
- Most plugins are gated with `lazyLoad.settings.event = ["BufEnter"]` (per-buffer load).
- Heavy/optional plugins gate on a command: `lazyLoad.settings.cmd = "..."`.
- LLM/AI plugins gate on `["VimEnter"]` so they don't block initial UI.
- `otter` gates on `BufReadPost` for `md,sql,jinja,quarto,ipynb` (embedded languages). The nixvim module's `autoActivate` is **disabled** (its global LspAttach hook would `require('otter')` on every LSP attach and throw on non-matching buffers that haven't lazy-loaded). A guarded, `pcall`-protected `LspAttach` autocmd (in `plugins.nix` `extraConfigLua`) replaces it.
- Plugins built from source via `buildVimPlugin` (in `nixvim-config/extra-plugins.nix`): `betterTerm.nvim` (CRAG666) and `herdr-nvim` (ChmaraX, rev `88a68c7` = v1.3.1 — Lua half only; its Rust sidebar half is installed imperatively via `herdr plugin install`).
- `nix-develop` gates on `BufReadPost *.nix`.

### When adding a new plugin
1. Verify it exists as a nixvim by-name module: `plugins/by-name/<name>/default.nix` at the pinned nixvim rev (see `flake.lock` → `nodes.nixvim.locked.rev`).
2. If present: configure via `plugins.<name>.enable = true;` + `settings = {...};` + `lazyLoad` if heavy.
3. If absent (e.g. `betterTerm.nvim`): build from source in `nixvim-config/extra-plugins.nix` using `pkgs.vimUtils.buildVimPlugin { pname = "..."; src = pkgs.fetchFromGitHub {...}; }`.
4. Register any user commands → keymaps in `keymaps.nix`, and the which-key group in the same file.
5. Update this `<leader>` group map table and `KEYBINDS.md` if the bind isn't visible in which-key.
6. Run `nix flake check` and `nix build .#NixVim`.

## dbt + Snowflake workflow

### Why the Snowflake tooling looks the way it does
`vim-dadbod`'s built-in `snowflake://` adapter shells out to `snowsql`, which nixpkgs only packages for `x86_64-linux` — it fails to evaluate on `aarch64-linux` (e.g. this repo's OrbStack/NixOS target on Apple Silicon). This is a local-eval observation, not an upstream-documented fact — re-verify before relying on it. `nvim-dbee` was evaluated as a dadbod replacement but has **no Snowflake driver** (tracked upstream: kndndrj/nvim-dbee#23, unmerged PRs #109/#186) and no CLI-shelling adapter mechanism to bolt one on. So both dadbod and dbee are out for Snowflake specifically. The replacement is the official **Snowflake CLI (`snow`)**, packaged as `snowflake-cli` in nixpkgs, driven through **overseer task templates** and **betterTerm**.

`snowflake-cli` itself has a build wrinkle: at `nixpkgs-unstable`/`nixos-unstable`, its `snowflake-connector-python` dependency fails its test suite on `aarch64-linux` (`test_log_debug_config_file_parent_dir_permissions` assumes the process isn't root; Nix's build sandbox always runs as root, so the test's `chmod`-based permission check never fires and the assertion fails). It is in the binary cache — no compile — on the `nixos-26.05` release channel (moved off the EOL `nixos-25.05` on 2026-11-07; still uncached on unstable). `flake.nix` therefore pins a second nixpkgs input, `nixpkgs-snowflake` (`github:nixos/nixpkgs/nixos-26.05`), used **only** to source `snowflake-cli`; everything else in the flake still comes from the main `nixpkgs-unstable` input. See the comment above `nixpkgs-snowflake.url` in `flake.nix`. Revisit/drop this pin once the upstream test is fixed.

### Run / compile / preview dbt models
All dbt operations are surfaced as **overseer templates** (`nixvim-config/overseer/dbt_tasks.lua`). Templates only register when `dbt` is on `PATH`. Run via `<leader>Or` (OverseerRun) and pick from the list:

- `dbt run` / `dbt run (current model)` — build, output in bottom split
- `dbt build` / `dbt build (current model)` — run + test + seed in one
- `dbt test` / `dbt test (current model)`
- `dbt compile (current model) — open compiled SQL` — compiles, opens `target/compiled/…/<model>.sql` in a vertical split, read-only. **This is the killer template** — review the expanded Jinja, then run it against Snowflake with `snowflake: run compiled SQL for current dbt model` (below).
- `dbt show` — inline preview without materialising
- `dbt parse` / `dbt ls` — fast pre-flight checks (no DB connection, ~1s)
- `dbt debug` — connection troubleshooting
- Selector variants: `dbt run --select +<model>` (with parents), `dbt run --select <model>+` (with children), `dbt run --select state:modified` (slim CI — requires `--state`), `dbt run --select tag:<N>`
- `dbt seed` / `dbt snapshot` / `dbt deps` / `dbt docs generate`

Output goes to a split via the `open_output` component (overseer's own rendering — does **not** use snacks.terminal or betterTerm).

### Querying Snowflake — dynamic results float + overseer
Connections come from `~/.snowflake/config.toml` (or `$SNOWFLAKE_HOME`) connection profiles — **never** put a password in a template or a keymap; `snow` itself refuses to read a `config.toml` with permissions wider than `0600`.

**Interactive runs** — `<leader>Qr` (line) / `<leader>Qv` (visual selection) / `<leader>Qb` (buffer) — go through `lua/sql_runner.lua`: the SQL is written to a temp file, executed via `snow sql -f <tmp> --format CSV --enable-templating NONE` (confirm-gated), parsed, and shown in `lua/query_result.lua`'s floating window — a table that re-renders to fit on every `VimResized`/`WinResized`. `snow`'s default TABLE output is deliberately **not** used for interactive runs: it's static ASCII sized at render time and unreadable in resizable terminal windows. `--enable-templating NONE` guarantees editor text (esp. dbt Jinja) reaches the server verbatim.

**Overseer templates** (`overseer/snowflake_tasks.lua`, reachable via `<leader>Or`/`<leader>Qo`) cover the batch/exploration side:

- `<leader>Qt` / `snowflake: connection test`, `snowflake: connection list`
- `snowflake: run compiled SQL for current dbt model` — runs `target/compiled/…/<model>.sql` (the *compiled* file, never the dbt source, since the source still has unexpanded Jinja that `snow sql` can't execute) — also confirm-gated
- `snowflake: describe current table/view (cursor word)`, `list warehouses`, `list databases`, `list tables (prompt database.schema)` — read-only, run unprompted

**Safety model:** every path that executes arbitrary/buffer SQL (sql_runner keymaps *and* overseer templates) shows a truncated preview and asks to confirm before running (a dbt `.sql` buffer can contain `DROP`/`DELETE`/`TRUNCATE`/`MERGE` and there is no undo). Read-only templates skip the prompt. No template runs a whole *project* of SQL files unattended — unlike `dbt run`/`dbt build`, there's no dbt-style DAG/state layer to bound the blast radius of running raw SQL, so batch execution is intentionally not offered.

**External-browser (SSO) auth:** set `authenticator = "EXTERNALBROWSER"` on the connection in `~/.snowflake/config.toml` / `connections.toml`, plus `client_store_temporary_credential = true` to cache the SSO token in the OS keyring (macOS Keychain on the host; Linux needs a Secret Service backend, typically absent in a headless VM → re-prompt every connect). This is why OrbStack runs are host-routed (see below). sqlit's Snowflake connections expose the same thing as the "SSO (Browser)" authenticator.

For a persistent interactive session (not a one-shot query), use **betterTerm** + a bare `snow sql` (opens the interactive REPL; note `-i` means `--stdin`, not interactive) rather than an overseer template — overseer's output panes are one-shot, not built for back-and-forth.

### sqlit (SQL TUI) + OrbStack host-preferred tools (`lua/host_tool.lua`)
[sqlit](https://github.com/Maxteabag/sqlit) ("lazygit of SQL") is built from upstream's flake — with its own pinned nixpkgs, no `follows`; the CI-tested build — with duckdb/postgres/mysql/ssh driver extras, plus `snowflake` only where `snowflake-connector-python` builds (not `aarch64-linux` — same root-test failure as `snow`; there, Snowflake is reached through the host Mac's sqlit instead). Driven from `lua/sql_runner.lua`:

- `<leader>Qsr` / `<leader>Qsv` / `<leader>Qsb` — run line/selection/buffer against a picked sqlit connection (confirm-gated, same resize-safe results float). Connection names come from `~/.config/sqlit/connections.json` (`$SQLIT_CONFIG_DIR` respected).
- `<leader>Qsi` — open the sqlit TUI in a snacks.terminal float (a proper Textual app, resize-safe).

**OrbStack host preference.** Inside an OrbStack machine, `lua/host_tool.lua` (setup called from `plugins.nix` extraConfigLua) prefers host macOS binaries for `snow`/`sqlit` via OrbStack's `mac` shim (`mac snow …`) when a host install is found (probed lazily via a login shell, cached): the SSO session, browser and Keychain all live on the Mac, so externalbrowser OAuth + token caching just work. stdio is proxied, so output/exit codes land in Neovim as usual. SQL always travels as a temp file passed with `-f` — written through the `/mnt/mac` shared mount when host-run (no stdin assumptions about the `mac` shim, no shell quoting anywhere). Detection is Linux-only: the `mac` guest shim on PATH, or `orbstack` in the kernel release string.

On OrbStack, `host_tool.setup()` also points `SNOWFLAKE_HOME` / `SQLIT_CONFIG_DIR` at the host's `~/.snowflake` / `~/.config/sqlit` (the Mac fs is mounted at the same `/Users/...` path in the VM, so both sides share one set of connections — externalbrowser connections store no password, so the differing OS keyrings don't matter), and sets `BROWSER=open` as a fallback so a VM-local externalbrowser flow can still open the Mac browser (the OAuth loopback redirect completes because OrbStack forwards machine ports to macOS `localhost`).

Native macOS uses local tools without OrbStack. `NIXVIM_SQLIT_BINARY` and `NIXVIM_SNOW_BINARY` optionally select absolute executable paths for local execution; invalid paths fail clearly. Home Manager sets the sqlit override to its workspace-aware wrapper so Nixvim’s bundled PATH cannot bypass it. Guest host preference still wins when available. Escape hatch: `:let g:host_tools_prefer_local = 1` forces local resolution (explicit override, then bundled PATH).

Connection profiles come from `~/.snowflake/config.toml` (or `$SNOWFLAKE_HOME`). Trap: if a `connections.toml` exists, `config.toml` entries are ignored — use `snow --info` / `snow connection list|test|set-default` to see which profile is actually active (`snow helpers import-snowsql-connections` imports legacy SnowSQL connections).

### Airflow
`overseer/airflow_tasks.lua` provides Astro CLI templates when `astro` is on PATH:
- `astro dev parse` — DAG parse validation
- `astro dev test <dag>` — pytest the dag
- `astro dev run <dag> <task> <date>` — run a task instance

Plus fallback `airflow dags test` / `airflow tasks test` templates that only register when `astro` is absent but `airflow` is present.

### C/C++ (clang ecosystem)
- **LSP**: `clangd` (from `clang-tools`) with `--clang-tidy --header-insertion=iwyu --completion-style=detailed`. clang-tidy runs *inside* clangd (reads `.clang-tidy`), so there is deliberately **no c/cpp entry in `lint.lintersByFt`** — a per-save linter pass would duplicate it. `clangd-extensions` adds `:ClangdAST`, memory usage, symbol info; `<leader>ch` switches source/header.
- **compile_commands.json is mandatory** for clangd: CMake projects get it via the `cmake configure` overseer template (`-DCMAKE_EXPORT_COMPILE_COMMANDS=ON`); Make/other projects use `bear make (regenerate compile_commands.json)`. clangd searches `build/` automatically.
- **Formatting**: `clang-format` via conform (`c`/`cpp`), style from the project's `.clang-format` or llvm fallback.
- **Debugging**: codelldb adapter (`dap.nix`; binary extracted from `vscode-extensions.vadimcn.vscode-lldb`, stdio transport). Launch/attach configs shared by `c`/`cpp`/`rust`. cmake-tools' DAP config also targets codelldb.
- **Build**: `cmake-tools.nixvim` module — executor set to **overseer**, so builds land in the same pane as every other task. Command-gated on `CMake*`.
- **Tests**: neotest + `neotest-gtest` (per-test run/debug from `<leader>T`). ⚠️ Declared as a raw-Lua adapter entry, **not** nixvim's `adapters.gtest.settings` submodule: nixvim wraps submodule settings in a direct call (`require("neotest-gtest")({...})`), but that plugin only exposes `.setup()` — the direct call would crash neotest at lazy-load. The package is therefore added via top-level `extraPlugins` (nixvim can't see dependencies inside `__raw` strings).
- **Offset encoding**: `clangd-extensions.enableOffsetEncodingWorkaround = true` — clangd defaults to utf-16 while blink-cmp negotiates utf-8.

### Send to a persistent terminal
For interactive dbt/`snow sql`/airflow shells, use **betterTerm**:
- `<leader>Xt` — toggle/open a new betterTerm tab
- `<leader>X1..5` — focus terminal 1–5
- `<leader>Xs` — send current line to the current terminal
- `<leader>Xv` — send visual selection (visual mode)
- `<leader>Xf` — send the whole file
- `<leader>Xr` — rename the current terminal
- `<leader>Xk` — kill the current terminal

See `docs/ownership.md` for the full AI-surface + terminal ownership inventory
(which surface owns which job).

### dbee (non-Snowflake connections)
`dbee` (`<leader>Qd` toggles its UI) is still wired up for ad-hoc exploration of databases it *does* support natively (postgres, mysql, sqlite, duckdb, clickhouse, bigquery, redshift, databricks, oracle, sqlserver, mongo, redis) — just not Snowflake.

### Aerial / sqls inside dbt models
- `filetype` stays `sql` on dbt `.sql` models (so `sqls` LSP works), with a small `ftplugin/sql.lua` (extraFiles in `plugins.nix`) adding Jinja-brace highlighting only (see below).
- `otter` (lazy `BufReadPost` for `md,sql,jinja,quarto,ipynb`) handles embedded-language LSP — e.g. SQL blocks inside markdown or `.sql.jinja` files.

### sqls — generic SQL intelligence (no Snowflake catalog)
`sqls` is enabled in `lsp.nix` for generic SQL intelligence on `.sql` files. It supports MySQL/PostgreSQL/SQLite3/MSSQL/H2/Vertica drivers only — **there is no Snowflake driver**, so a `~/.config/sqls/config.yml` Snowflake connection cannot yield schema/table/column completion. Keep sqls for generic SQL editing; use the `snow` CLI templates (`<leader>Q*`) for Snowflake work. (See the sqls README for the supported-driver connection format.)

## Docker

Self-contained Docker images via `dockerTools.buildImage` (entrypoint `/bin/nvim`). Three helper scripts in `docker/`:

```bash
./docker/docker-run-registry.sh [PROFILE] [--] [NVIM_ARGS...]   # Docker Hub (no Nix needed)
./docker/docker-run.sh [PROFILE] [--] [NVIM_ARGS...]            # local Nix build fallback
./docker/docker-export.sh [PROFILE]                             # portable tar.gz
./docker/docker-push.sh [PROFILE]                                # maintainer push to Docker Hub
```

See README.md for full details.

## Things to avoid

- Do **not** enable `copilot-lsp` — sidekick NES is intentionally disabled (CLI-terminal mode only).
- Do **not** wire `copilot-lua` completion — sidekick and codecompanion own the AI surface; `copilot-lua` is disabled.
- CodeCompanion owns `<leader>a`. `extra-plugins.nix` configures the `:Herdr` command, and `keymaps.nix` adds its mappings in legacy Herdr panes after `VimEnter`. Preserve mappings already claimed by a startup package.
- Do **not** introduce `telescope.nvim` / `plenary.nvim` standalone dbt plugins (`dbt.nvim`, `dbtpal`) — overseer + snacks picker cover the workflow and bit-rot less.
- Do **not** re-add `vim-dadbod`/`vim-dadbod-ui`/`snowsql` for Snowflake — `snowsql` is unsupported on `aarch64-linux` (see "Why the Snowflake tooling looks the way it does" above). `nvim-dbee` is not a substitute either — it has no Snowflake driver.
- Do **not** add a `--password`/credential flag to any Snowflake overseer template or keymap — connections must come from `~/.snowflake/config.toml` connection profiles.
- Do **not** display `snow sql` / `sqlit query` default TABLE output for interactive query runs — static ASCII tables are sized at render time and unreadable in resizable terminals; use the CSV → `query_result` float (`lua/sql_runner.lua`) instead. Overseer task panes (batch-oriented, one-shot) are the exception.
- Do **not** expect Snowflake to work from nixpkgs' `sqlit-tui` package — it omits `snowflake-connector-python`, and sqlit's driver wizard can't install into the Nix store. sqlit here is built from upstream's flake with driver extras (see `flake.nix`).
- Do **not** enable `none-ls` — the block is intentionally removed in favour of `nvim-lint` + `conform-nvim`.
- Do **not** split `keymaps.nix` into per-area files without a follow-up; it's a single large file by choice (currently ~2200 lines).
- Do **not** map a bare prefix of a Neovim default (e.g. `gr` — prefix of `grn`/`gra`/`grr`/`gri`), or override core motions like `{`/`}`: the sweep asserts both. Check `:map <key>` against the built-ins before claiming a key.
- Do **not** create autocmds inside `ftplugin/*.lua` (`extraFiles`): the file already runs once per buffer, so every autocmd it creates leaks globally per buffer. Buffer-local setup only; global autocmds go in `extraConfigLua` with an augroup.
- Do **not** declare a nixvim plugin whose nixpkgs package lists another configured plugin in `dependencies` without checking `pack/*/start`: nixvim installs dependencies eagerly, so a lazy-loaded plugin can end up on the rtp twice (see codecompanion-history below).

## Pinned versions (relevant to plugin availability)

From `flake.lock` (updated 2026-11-07):
- `nixvim` rev: `453dc9c5037e6d1bec81d2a51ddacd58a2f44e9c`
- `nixpkgs`: `nixpkgs-unstable` (rev `4fe25e12eb9f4c744966dd3de5a05246cf098601`)
- `nixpkgs-snowflake`: `nixos-26.05` — feeds **only** `snowflake-cli` (see "Why the Snowflake tooling looks the way it does" above); everything else still comes from the main `nixpkgs` above.
- `sqlit`: `github:Maxteabag/sqlit` — deliberately **no** `follows`; upstream's own pinned nixpkgs is the CI-tested build. Driver extras are set in `flake.nix` (`snowflake` only where the connector builds — not `aarch64-linux`).
- `flake-parts`: its `nixpkgs-lib` follows the main `nixpkgs`.

Available as nixvim by-name modules at this rev: `sidekick`, `codecompanion`, `codecompanion-history`, `otter`, `nix-develop`, `dbee`, `dap-virtual-text`, `treesitter-textobjects`, `copilot-lsp`, `blink-compat`.

**nvim-treesitter is the `main` branch.** nixvim maps `highlight`/`indent` onto `vim.treesitter.start()`/`indentexpr`, but the `master`-era API is gone: no `:TSModuleInfo`/`:TSBufToggle`, no `incremental_selection` module (use Neovim 0.12's `an`/`in`), and `treesitter-textobjects` is configured by calling its own `setup()` + keymaps (shared/editing.nix) — nixvim's module only installs it.

**Not** as nixvim modules (built from source): `betterTerm.nvim` (CRAG666, `extra-plugins.nix`, rev `39bac98`) and `herdr-nvim` (ChmaraX, `extra-plugins.nix`, rev `88a68c7` = v1.3.1 — the Lua half; the Rust sidebar daemon comes from `herdr plugin install ChmaraX/herdr-nvim`, which is imperative by design).

`codecompanion` is a by-name module at nixpkgs' **20.0.1** (v20 adds `skills`, `integrations.herdr` and the `insert_edit_into_file` → `edit_file` tool rename). The former `packageDecorator` pin is gone. ⚠️ If a pin is ever needed again, use `packageDecorator`, never `package` (a pkgs *path*; a derivation passed there is **silently ignored**). Its `settings` is freeform, so everything reaches `require("codecompanion").setup()` verbatim (no `extraConfigLua`); never set the stale `strategies` alias. Chat history comes from the separate `codecompanion-history` module (own `plugins.codecompanion-history` block) — `extensions.history.enabled` alone is a **load error**, because that extension ships in that plugin, not in codecompanion. ⚠️ nixpkgs' `codecompanion-history-nvim` declares `codecompanion-nvim` as a dependency, which nixvim would install **eagerly into `start/`** next to the lazy `opt/` copy — two copies on the rtp, and when their versions differed `require("codecompanion")` silently mixed them. `plugins.codecompanion-history.package` therefore drops that dependency (keeping it only as a `nativeCheckInputs` for nixpkgs' require-check). The smoke suite asserts exactly one copy.
`snowflakeCli` (from the `nixpkgs-snowflake` input, see `flake.nix`) and `sqlitPkg` (from the `sqlit` input) are passed into `nixvim-config` via `extraSpecialArgs` and added to `extraPackages` in `dependencies.nix`. `herdr` comes from the main `nixpkgs` input (0.9.5 at the locked rev, satisfying herdr-nvim's ≥ 0.7.5 requirement — no separate pin needed).
