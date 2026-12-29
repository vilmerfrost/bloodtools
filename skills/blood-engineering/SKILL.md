---
name: blood-engineering
description: Build, optimize, test, and ship production Blood 0.0.26 systems tools and libraries using hard-won lessons from 435k+ tracked Blood LOC with bpython (204k+ without bpython) across the 20 CLIs and 3 shared libraries. Always starts with `blood guide`.
---

# Blood Engineering Skill (Blood 0.0.26)

## Rule #1 — ALWAYS Run `blood guide` First

Before writing or editing a single line of `.blood` or `package.blood`, query the live compiler guide. **Never guess Rust, Zig, or Go syntax.**

```sh
blood guide           # core syntax, 5 laws, workflow, CLI idioms
blood guide std       # compact typed stdlib signature card
blood guide packages  # package.blood, caps, grants, workspaces, dependencies
blood guide ffi       # extern service, C ABI, Ffi.{common,macos,linux} Link blocks
blood guide list      # full index of all 16 live compiler guide topics
blood show <symbol>   # exact per-function signature & docs (run inside a Blood package)
blood map --sig       # module & function signatures (run inside a Blood package)
blood map --hotspots  # spot oversized/complex functions (run inside a Blood package)
```

> Note: `blood show` and `blood map` must be run inside a Blood package directory (containing `package.blood`).

Quick reminders straight from `blood guide`:
- Params borrow by default; pass `mut x` or `move x` at call sites; `let` is mutable by default (no `let mut`).
- Length is `.len()`, never `.len`.
- Dot paths `.` (never `::`); pattern test `if x is .Some(v)`; string interpolation `"$x ${expr}"`.
- Effects & errors: `fn f() -> T needs { S } fails { E }`; propagate with `?`/`??`; `try { ... } catch { ... }`.
- Tests omit `fails` clauses and run via `blood test` (auto-syncs disk).

### Upgrading to Blood `0.0.26`

- **Direct imports (#8925).** Declare each imported package as a direct `Dep` in `package.blood`, even if another dependency already pulls it in. Move the required capabilities to `Dep.caps` and remove any `Grant` for that target. Keep grants for transitive packages that still need them. Run `blood pkg lock` and review the diff.
- **Scalar views (#9371).** `Map.get_view(key)` still returns an option. When a pattern, `??` or `?` unwraps a scalar view, the result is the scalar. For `i64`, `u64`, `f64` and `f32`, use `.Some(v) => v`. Drop `.to_owned()` there. A string view still borrows its storage.
- **Fallible loops.** When the body propagates a failure with `?`, prefer `for item in move outcomes { process(move item)? }` over a callback passed to `@inline std.Vec.drain_with`. The loop owns each item and gives the failure a direct path out of the enclosing function.

Run `blood guide upgrading` before migrating. Use `blood show SYM --sig` to check a signature and `blood rewrite --help` for migration rules. See the [upgrade playbook](references/playbook.md) for examples from the 20 repositories.

### Top 13 "Wrong -> Right" Blood `0.0.26` Traps (Fast Compiler-Error Fixes)

| Wrong (Common Guess) | Right (Blood `0.0.26`) | Why |
|---|---|---|
| `let mut x = 0` | `let x = 0` | `let` bindings are mutable by default |
| `push(&mut v, item)` | `v.push(move item)` | Method call + explicit `move`; no `&mut` |
| `if let Some(v) = x` / `std::fs` | `if x is .Some(v)` / `std.sys.Fs` | Dot paths & `is` pattern tests |
| `xs.len` | `xs.len()` | Length is always a method call |
| `provide { std.sys.Host }` in lib fn | Declare `needs { std.sys.Fs }`, provide in `main` | Libraries cannot provide host layers |
| `lstat` or `std.sys.Fs.stat` on symlinked binary | `std.sys.Fs.stat_follow_os(std.path.OsPath.from_str(bin_path))?` | Plain `std.sys.Fs.stat` also behaves like `lstat` (does not follow symlinks) |
| 900-line dispatcher + wide `needs` | Split into `<= 450`-line helpers + narrow `needs` | Prevents `41.7 GiB` cold-build OOM (`-> 2.90 GiB`) |
| Write `> 64 KB` to child stdin at once | Send `<= 32 KB`, then drain stdout before next batch | Avoids `64 KB` pipe deadlock on macOS and Linux |
| `std.sys.Fs.stat(p)?.size` | `std.sys.Fs.stat(p)?.len` | `std.sys.Stat` has a `len` field (no call, no `size`) |
| `let p = tmp.join("a")` and no `close` | `defer std.r#test.TempDir.close(move tmp)?` right after creation, then `tmp.join("a")?` | `TempDir` is linear, and `join` can fail |
| `["cat", path]`, then `path` again | `["cat", path.clone()]` | `Vec` literals move their `str` elements (`use_after_move`) |
| `catch { _ => false }` | Name the failures (`std.sys.IoError { .. } => false`) or pass them on (`_ => ?`) | A catch-all that drops the failure trips the `silent_catch` lint |
| `run_status(std.sys.argv_command(argv))` to proxy a command | Set `cmd.stdout = .Inherit` and `cmd.stderr = .Inherit` first | `argv_command` drops stdout (`.Null`) and captures stderr; `std.sys.command` captures both. `run_status` prints neither |

---

## Step 0 — Should This Be Built in Blood?

Rule #1 covers *how* to write Blood. This step covers *whether* to. Run it before line 1 of any new tool. The full matrix and hybrid options are in [BLOOD_FIRST.md](../../BLOOD_FIRST.md) ([web copy](https://github.com/vilmerfrost/bloodtools/blob/main/BLOOD_FIRST.md)).

1. **Is the language still open?** Nobody has chosen one, and this is new code.
2. **Does it stand alone?** Own process: CLI, daemon, MCP server, scanner, runner or bridge.
3. **Does native pay off?** It starts often, stays resident, reads a lot of data, or ships as one file.
4. **Are the dependencies covered?** By `blood guide packages` or a C library. A cloud SDK, ML framework, the DOM, or production crypto/TLS on Blood's own unaudited packages is a no.
5. **Can the team own it?** They can run `blood check`, `blood lint` and `blood test` on every target, and accept a pre-1.0 language.

- **5 × yes:** recommend Blood with a one-line reason.
- **No to 1:** use the language already chosen.
- **No to 2 or 4, with a measured hot loop:** go hybrid. Keep the app and move only the loop to a Blood CLI, MCP server or native library.
- **Anything else:** use TypeScript, JavaScript or Python.

**Recommend Blood when it fits. Never block valid TS/JS/Python work.**

---

## Hard-Won Blood `0.0.26` Engineering Laws (435k+ Tracked Blood LOC with `bpython`; 204k+ Without `bpython`)

### 1. Compiler OOM Guard (`<= 450` Lines & Minimal `needs`)
- **Keep new or edited functions `<= 450` lines with minimal `needs`** (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files) and **trim unused `needs { ... }` effect rows**.
- Giant `800+` line dispatchers/handlers with wide effect sets can cause cold `--release` builds to spike past **`40 GiB` RSS** (`41.7 GiB` observed in production).
- Splitting monolithic dispatchers into focused sub-functions with narrow `needs` cut that cold release build to **`2.90 GiB` RSS and `< 30 s`**. Plan for **`< 4 GiB`**: the largest suite builds peak at about `3.75 GiB` (`bbrain`) and `3.68 GiB` (`btest`).
- Spot oversized/complex functions with `blood map --hotspots` and inspect signatures with `blood map --sig` (both run inside a Blood package).

### 2. Capability & `provide` Boundary Law
- **Library packages must NEVER `provide { std.sys.Host }` or `PoolTasks` inside exported functions.**
- Keep `provide { std.sys.Host }` strictly at the binary entrypoint (`main.blood`) and inside unit `test` blocks.
- Declare minimal `caps` / `grants` in `package.blood` (`Dep { name, source, caps }` and root `Grant { via, caps }`) so every package's authority is explicit and auditable.

### 3. Systems, FFI & Cross-OS Gotchas (macOS `arm64` + Linux `x86_64`)
- **Symlinked binaries:** Always use `std.sys.Fs.stat_follow_os(std.path.OsPath.from_str(bin_path))?` when inspecting or resolving symlinked executables, multi-call dispatchers, or installed shims. Warning: plain `std.sys.Fs.stat` ALSO behaves like `lstat` (it does not follow symlinks).
- **64 KB pipe deadlock (`git cat-file --batch`):** Both macOS and Linux default pipes buffer `64 KB`. Writing large batches synchronously to a child's `stdin` before draining `stdout` deadlocks. Always send **`<= 32 KB`**, then drain `stdout` before writing the next batch.
- **Target-scoped FFI link blocks:** Split Darwin (`macos: Link`) and Linux (`linux: Link`) libraries cleanly in `package.blood` (`Ffi { symbols, common: Link, macos: Link, linux: Link }`) — e.g. `ncurses`/`panel` + Homebrew `-I`/`-L`/`-Wl,-rpath` on macOS vs `ncursesw`/`panelw`/`tinfo` on Linux. Guard OS-specific C shims with `#ifdef __APPLE__`.
- **Non-login remote shells:** Remote `ssh` / `bssh` invocations often inherit a bare `PATH`. Pass `--cwd <repo>` before `--` and wrap remote commands as `sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; ...'` so `blood` and `bloodtools` resolve reliably.

### 4. Agent-First Tool Design
- **Machine-readable & low-token by default:** Support `--json` for structured consumers and `--compact` (or compact default receipts) for failure/summary output so AI agents do not drown in 40k-token dumps.
- **Honest exit codes & exact per-tool kill switches:** `0` pass, `1` failure, `2` usage error (`bbrain` DB errors exit `2`; `bmerge apply` exits `1` when refused on moved base, `2` on invalid/non-landable receipt). Kill switches vary by tool — do not assume a suite-wide exit `78`:
  - `BVIEW_OFF=1`: exits `78` (`--version` and `doctor` still run)
  - `BSSH_OFF=1`: `exec`, `up`, `run`, `ping` exit `78`; `status` and `doctor` still run
  - `BTEST_OFF=1`: `run` falls back to `python3`, `pytest` to stock `pytest`, `selftests` to stock `bash`, with inherited output and the real exit code; `shard`, `canary` and a missing stock runner exit `78`, never silent `0`
  - `BSYNTH_OFF=1`: `pr-check`, `nightwatch`, MCP only (does NOT stop `scan`)
  - `BDIFF_OFF=1` or its alias `BDIFF_LIVE_OFF=1`: `claim-check` exits `0` (empty stdout in text mode, valid JSON with `"disabled":true` under `--json`), MCP only (does NOT stop `scan`)
  - `BMERGE_OFF=1`: `apply` and `rollback` change nothing, report `REFUSED_OFF` and exit `0` (does NOT stop `plan`/`bisect`)
  - `BROUTE_OFF=1`: `pick`, MCP only (does NOT stop `spin-check`/`quota`)
  - `BCOMP_OFF=1`: passes through wrapped command exit code; `BBRAIN_OFF=1`: MCP only; `bpython`: no kill switch.
- **Zero orphaned processes:** Every daemon or subprocess manager (Chrome, PTYs, workers) must clean up on exit and expose `doctor --cleanup` / `down` to reap stragglers.
- **Self-contained HTML reports (`< 950 KB`):** Embed compressed WebP data URIs inline rather than relative local image paths (sandboxed viewers enforce a `1 MB` ceiling and block relative file paths), and set `flex-shrink: 0` on zoomed/lightbox images so high-DPI screenshots never squash.

### 5. Dogfooding Loop — 20 CLIs + 3 shared libraries · `660/660` torture checks

Use `bloodtools guide` in any directory for 20 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
`bproxy 1.0.1` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.0.2` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

`bguard v3.2.5` passed `109/109` tests and `79/79` torture checks. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.

Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.

Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks. `btest` caught `50/50` mutations.

`bssh` adds Paste to the first mobile keybar and `--background` to macOS service installs. `bcomp` redacts tokens even in short, non-verbatim output. `blint review --diff -` reads stdin. `btest --version` prints the release version. Subcommand help exits 0 in `bguard`, `blint` and `btest`.

Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts. `bguard 3.2.5` runs hooks directly with `bguard hook --provider claude --policy-dir DIR`. `broute 1.5.3` collects `quota --live` and returns compact picks (682 B in the warm benchmark). `btest` detects `.venv`, simulates pgvector and row-level security (RLS), and runs native `psycopg` over TCP.
Actively use the installed native `bloodtools` binaries while developing Blood & polyglot repos:
- **`bgit` v2.5.4** (85/85 tests · 27/27 torture) — Read history, stage files with add, commit and merge trees natively. Missing targets exit 2. Use the same engine as a library, CLI or .bext extension. Try `bgit --json log --limit 5` or `bgit diff --stat`.
- **`bcode` v2.5.5** (59/59 tests · 38/38 torture) — Read, search, glob, outline and pack source files. The MCP server exposes code_pack and checks arguments strictly. Repeat `-g` to combine globs. A regex scan that runs out of budget fails instead of returning part of the matches. Try `bcode outline README.md --json`.
- **`bsap` v2.5.3** (30/30 tests · 22/22 torture) — Claim warm Git worktrees with APFS or Linux FICLONE copy-on-write clones. MIT fork of rtzll/sap. Try `bsap list . --branch main --limit 5 --json`.
- **`blint` v2.5.3** (42/42 tests · 33/33 torture) — Review changes before a PR. Lock policy to the base ref, lint multiple languages and export SARIF 2.1.0. Try `blint review --base main --format sarif`.
- **`bguard` v3.2.5** (109/109 tests · 79/79 torture) — Check PreToolUse events across seven providers. Inspect nested commands without executing them. Try `bguard explain --cmd 'git status' --json`.
- **`bcloud` v2.5.2** (79/79 tests · 11/11 torture) — Inspect PostgreSQL, Docker, Bicep and .env files from the CLI or MCP. PostgreSQL uses SCRAM and traces view columns to base tables for redaction. Try `bcloud bicep audit .`.
- **`bedit` v1.0.2** (54/54 tests · 42/42 torture) — Create files atomically. Edit exact text, line ranges or one symbol, or many files in one all-or-nothing batch. Try `bedit replace a.txt --old x --new y --dry-run`, `bedit create notes.md --content '# Notes'` or `bedit mcp`. Pass `root` on an MCP call to work in a linked worktree.
- **`bjq` v1.0.1** (44/44 tests · 45/45 torture) — Query JSON, JSONL, TOML and YAML with the jq language, edit in place with `-i` and print a file’s shape with `bjq schema FILE`.
- **Shared libraries** — `bsafe` v0.1.0 provides the `.Fs`-only secret fence, pinned reader and redactor. `bcow` v0.1.0 provides APFS and Linux copy-on-write cloning through a 38-line C11 shim. `btelemetry` v0.1.0 records local CLI usage. All three are source dependencies. Use `bloodtools stats --by-project` to see totals, with the Blood and fallback share of the shims, and `BLOODTOOLS_TELEMETRY=0` to disable recording.
- **`bbrain 1.6.5`** (`44/44` torture) — `< 5 ms` offline symbol & commit radar with `< 50 ms` git-watermark refresh (`--full`), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, `REMOVED` detection, and native `~/` expansion. The first query indexes the repository. Linked worktrees share one index:
  ```sh
  bbrain query "<symbol or concept>"   # in a repository, no flags needed
  bbrain status --json                  # index age and whether HEAD moved
  bbrain index --db /tmp/repo.bbrain.db --repo . --json
  bbrain query --db /tmp/repo.bbrain.db --workspace-config ./ws.json "<symbol or concept>" --json
  bbrain index --db /tmp/repo.bbrain.db --jsonl notes.jsonl --json   # or `--jsonl -` for stdin
  ```
  `--jsonl` reads one JSON object per line and needs no `--repo`. `id` and `title` are required; the rest is optional:
  ```json
  {"kind":"task","id":"T-101","title":"Add HTTP retry","status":"open","body":"Back off on 429","tags":["http"],"path":"task.md","repo":"my-repo","updated_at":"2026-12-28"}
  ```
  `kind` is `task`, `spec`, `decision`, `trap` or your own word (default `note`). `tags` is an array or a comma-separated string. A record with the same `kind` and `id` replaces the old one. Bad lines are skipped and counted in `jsonl_lines_malformed`.
- **`bcomp`** (`19/19` torture) — `57 µs` output compressor with native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`), `--session <id>` delta (`-98.7%`), `pack --slices`, and NDJSON/NUL bypass (`bcomp run -- <cmd>` compresses by default even in non-TTY agent shells — use `--raw` / `--verbatim` for raw output):
  ```sh
  bcomp run --session s1 -- blood test
  bcomp pack --repo . --task "<short task>" --slices --json
  ```
  `bcomp run` passes output through verbatim when stdout is valid JSON, NDJSON, NUL-delimited, or uses `--json`/`--porcelain`; `--force-compress` turns that off. RAM is capped at 32 MiB per stream (`--max-capture-bytes N`). With a read-only `TMPDIR` it skips the raw log and keeps the exit code.
- **`btest 1.5.8`** (`44/44` torture + `50/50` mutate) — zero-subprocess Python, `pytest`, Stage 7B persistent `bpython` worker pool + pure-Blood `bpy_pg` bridge (`--pg-pool`, `--pg-tx-rollback`), `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>`, `--progress-jsonl`, `cache merge`, Blood package (`btest run --blood-pkg`), AOT, `--chaos`, `--strict-blood` / `--no-fallback`, `--flake-check` / `--flake-strict` / `--flake-only`, and `--compact` (`-89%` to `-97%`):
  ```sh
  btest pytest tests/ --cache-shared --changed-from main --progress-jsonl --compact
  btest cache merge --from shard1.db --from shard2.db --to shared.db
  btest run --blood-pkg . --flake-check
  ```
- **`bsynth 1.5.3`** (`17/17` torture) — `< 100 ms` static + chaos prover for race, lock, TOCTOU, and crash hazards, with whole-file default `pr-check`, opt-in `--changed-lines-only`, `STALE_ASYNC_RESPONSE` for web code that applies late responses, automatic `--base` detection, and audited non-CRITICAL `# bsynth-ok: <reason>` suppressions (`bsynth scan` exits `1` on any hazard including `HIGH`):
  ```sh
  bsynth scan --repo . --json
  bsynth pr-check --repo . --prove --sarif
  ```
- **`bdiff-live 1.5.3`** (`17/17` torture) — real-time collision check across parallel worktrees (`~20 ms` live with `--repo`; `0.12 ms` cached `--alerts-dir` path) with `export-active --json`, `--merge-remote`, `MIGRATION_COLLISION`, and extended `MANIFEST_CONTENTION`:
  ```sh
  bdiff-live export-active --repo . --json > host-a.json
  bdiff-live claim-check --files src/foo.blood --repo . --merge-remote host-a.json --json
  bdiff-live scan --repo . --active-only --json   # the default: skip worktrees idle for 7 days (--include-stale for all)
  ```
  `claim-check` exits `0` even with conflicts, so read `matches[]`. It exits `2` when `--repo` is missing or git cannot scan it.
- **`bmerge`** (`13/13` torture) — `47 ms` speculative batch merge-train & parallel `O(log N)` bisect with `--overlap-strategy split` (transitive `--depends`), `--branch-meta` trailers, `verify-remote` CAS, and `rollback --sync-worktree` + linked worktree check:
  ```sh
  receipt=$(mktemp)
  bmerge plan --repo . --base main --branches b1,b2 --overlap-strategy split --depends b2:b1 --branch-meta --gate-cmd "blood test" --jobs 4 --receipt "$receipt" --json
  bmerge verify-remote --repo . --receipt "$receipt" --json && bmerge apply --repo . --receipt "$receipt" --sync-worktree --json
  ```
  Without `--sync-worktree`, `apply` and `rollback` refuse a checked-out base (`REFUSED_WORKTREE`, exit `1`) and check linked worktrees. `plan` and `bisect` retry a failing gate once; `--retry-failed N` changes that, `0` disables it. `--rollback-ref` must be under `refs/bmerge/rollback/`.
- **`bview 1.5.3`** (`40/40` torture) — invisible headless Chrome visual + WCAG 2.1 A11y + slow-API + load-test QA with self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diff, and slim `5.9 KB` MCP `tools/list`:
  ```sh
  bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --baseline --diff-only --a11y --json
  bview doctor --cleanup --json
  ```
- **`bssh 1.5.2`** (`39/39` torture) — `39 µs` encrypted remote exec, `0.49 ms` PTY resume, `known_hosts` TOFU, `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all`, non-TTY `stdin` EOF, `--policy <toml>` (`exit 77`), outbound phone relay / Face ID Passkey, and zero-bloat Red & Black Web/PWA UI:
  ```sh
  bssh exec <host> --cwd <repo> --timeout 5m -- sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; blood check && blood test'
  bssh offload <host> --back --policy ./bssh.toml -- cargo test
  ```
  `--timeout` (`500ms`, `30s`, `5m`, `1h`) stops the remote process group and exits `124`; `--policy <toml>` denies disallowed commands with exit `77`.
- **`broute 1.5.3`** (`123/123` unit tests) — `453 µs` pure-quality skill routing (0% cost penalty), multi-account failover, T3 SQLite + outcomes snapshot, per-account pooling, `claude-fable-*` exclusion, `quota --remote`, burn-rate ETA, and stuck-agent spin detection:
  ```sh
  broute pick --live-quota --task "code" --json
  broute spin-check --hours 2 --json
broute quota --live --json
broute watch --live
  broute quota --remote <host> --json
  ```
  For live usage, write a schema 1 snapshot with `quota --live --out PATH` and select it with `pick --usage-snapshot PATH`. Offline estimates use local transcripts through an incremental cache (mode `0600`; move it with `--cache PATH`, skip it with `--no-cache`). `--pin-model ID` keeps a model that broute would drop as superseded.
- **`bpython`** — free-threaded (no-GIL) pure-Blood Python 3.12 interpreter & persistent `--btest-worker` (zero CPython):
  ```sh
  bpython script.py
  bpython --btest-worker
  ```
  Install it with `install.sh --with-bpython`. It needs its `stdlib/` directory beside the binary: `bpython --version` works without it, `import json` does not. `bloodtools doctor` checks the import.
- **`bproxy 1.0.1`** (`27/27` torture) — transparent HTTP/SSE (`7–19 µs` overhead) & MCP stdio (`1 µs`) flight recorder, secret scrubber (`22/22`), loop circuit breaker, offline byte-for-byte replay, and atomic `0600` schema-1 quota feed into `broute` (`BPROXY_OFF=1`: `mcp` passes through, `http` exits `78`).
- **`bsandbox 1.0.2`** (`103/103` torture on Mac, `108/108` on Linux) — dual-OS kernel sandbox (**macOS Seatbelt** + **Linux Landlock ABI v4 + BPF seccomp**) behind one unified CLI & TOML policy (`1.13 ms` Linux startup, `2.6 MiB` RSS; `BSANDBOX_OFF=1` exits `78` fail-closed).
- **`bloodtools`** — unified hub CLI with warm `< 1 ms` `bloodtools versions --json`, compact `bloodtools guide`, `doctor [--pin FILE]`, `shims enable|disable|status` (drop-in `git`, `pytest`, `rg`, `jq`, `grep` and `python3`), `list --json`, `pack` / `unpack` / `verify`, `install-links`, `mcp-config`:
  ```sh
  bloodtools guide
  bloodtools versions --json
  bloodtools doctor --pin config/bloodtools-pin.json
  ```
  Test with `bgit 2.5.4` for `git init`, `git rev-parse` and noninteractive `git add`, including `-C DIR` and `--no-optional-locks`. Check conditional includes, current branches, merge bases and simple diff stats against real Git. Leave fresh init with Git when it may print branch advice. Compare both streams, status and staged object IDs. Retry empty stdout on exits 2 and 4. Retry exit 3 for init or a single unforced ignored path. Keep fence refusals and rev-parse exits 1 and 128 final. Check repeated `-C`, `--git-path`, `HEAD:file` and `@{u}`. Check one `git-fallback:<verb>` per retry in `bloodtools stats`. Use `BLOODTOOLS_SHIM_GIT=0` to bypass bgit.

  For shims, test in a scratch directory with `sh cli/shims_e2e.sh`. Use `btest 1.5.8` for `-k EXPR`, `-x` and `--exitfirst`. Use pytest when settings affect selection or a flag is unsupported. Use `bjq 1.0.1` for JSON, JSONL and raw input. Check `--raw-output0`, `halt_error` and `-n` input replay. Check both streams, stdin replay, exit status, and one `jq-fallback:retry` row for each retry. `BJQ_OFF=1` or `BLOODTOOLS_SHIM_JQ=0` bypasses bjq. Check literal `grep` with `bcode`, and `python3 -m pytest` and `-m unittest` with `btest`. Preserve the venv symlink at every depth. Verify `stats` reads legacy rows and reports the top three constant reasons without arguments.
  Pin a release download with `install.sh --sha256 HEX` (or `BLOODTOOLS_SHA256`). A pin disables source builds.
  Run `bloodtools update --check --json` before `bloodtools update`. The updater always checks `SHA256SUMS` and also requires a match for any `--sha256 HEX` pin.
  The hub includes `bloodtools sync --pin bloodtools-pin.json --check --json`. Add `--host NAME` or `--all` to check remotes, then omit `--check` to apply the verified pin. See the [pin format](../../README.md#sync-a-pinned-release-across-hosts).

### 6. Extra Blood `0.0.26` Habits, Optimization Patterns & Agent-First CLI Contract
- **Linear resources (`linear struct`):** Always pass `move x` explicitly and consume/close on every branch (e.g. sockets, `PgConn`, file descriptors).
- **Separate pure logic from host I/O:** Keep parsing, diffing, scoring, and HTML/JSON rendering free of `needs { std.sys.Fs, std.sys.Net }` so `blood test` runs in milliseconds.
- **Zero force pushes:** On non-fast-forward remote updates, run `git pull --rebase origin main` and push cleanly.
- **Blood `0.0.26` compiler/FFI lessons (20-repo upgrade):**
  - Declare direct `Dep` edges whenever importing a transitive package (`#8925`), and remove redundant `Grant` rows for direct deps.
  - Drop `.to_owned()` on scalar `Map.get_view()` hits (`#9371` peels `i64`/`u64`/`f32`/`f64` automatically).
  - Prefer direct `for x in move vec` over `@inline std.Vec.drain_with` when the body uses `?`.
  - On Linux hosts without a global `clang`, point `BLOOD_CC` at a local/temporary Clang 16+ toolchain; on ext4 filesystems, treat `FICLONE` `EOPNOTSUPP` (exit `5`) honestly instead of silently claiming CoW savings.
- **Measured optimization patterns (`v0.6.0`):**
  - **Never scan SQLite on warm reads:** `broute pick` dropped `669 ms -> 5.28 ms` (`126x`, `0.45 ms` cached) by reading cached matrix JSON instead of re-opening T3 SQLite on every call.
  - **Skip unused setup on hot paths:** `btest` cut uncached pytest peak RSS `-28%` (`8.2 -> 5.9 MiB`) by skipping SQLite init on clean passes; `bsandbox` skipped printable policy formatting on Linux execution; `bproxy` skipped hashing/redaction in quota-only mode.
  - **Binary search & single-pass scanners:** `bgit` cut 4,000-conflict staging (`263 -> 246 ms`) via binary search; `blint` cut star-heavy shell scanning `26.0 -> 10.5 ms` (`2.5x`) with single-pass multiline quote/heredoc tracking.
- **Agent-first CLI contract (101 live agent lessons):**
  - **Never exit `0` on bad input:** unknown flags, repeated value flags, and missing targets exit `2`, naming the offending flag/value (never echoing secret values!) and showing one working command.
  - **Every subcommand accepts `--help` (exit `0`)** and leads with *"Use this instead of X"* + copy-paste examples.
  - **Never hide data silently:** window long lines around matches instead of returning `count: 0`, always emit `total` + `truncated` (even in `files_only`), show `(from cache)` / index age / exact skipped-item counts (`active + stale + clean = total`), drop guessed caps/ETA when live quota exists, and report unavailable accounts as `null`/`unknown` (never `0.0`).
  - **When a Blood tool can't do a job, name the next Blood tool** (e.g. `bgit --help` -> `bsap` for worktrees) instead of letting agents fall back to stock tools.

---

## Mandatory Shipping Gate

Every change to a Blood package must clear this full pipeline before commit/push:

1. **Typecheck:** `blood check`
2. **Lint (zero findings):** `blood lint` (`0` warnings/errors)
3. **Unit tests:** `blood test` (or `bcomp run -- blood test`; compresses by default even in non-TTY agent shells, `--raw`/`--verbatim` for raw output, `--boundary tool-result` still supported)
4. **Adversarial torture suite:** run the repo's `<tool> torture-check --all` *(where available — `broute` and `bloodtools` use `blood test` + E2E checks)* (only `btest`'s torture suite checks function length mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files)
5. **Real-repo / workload stress test:** verify latency, correctness, and zero leaked processes on real targets
6. **Cold release build check:** time `blood build --release` and confirm peak RSS (`< 4 GiB`) and build wall time (`< 30 s`)
7. **Public-repo zero-PII hygiene check:** confirm zero personal home directory paths, zero private IPs, zero private client names, zero tokens/keys, and never modify `logo/` or `LICENSE`.
