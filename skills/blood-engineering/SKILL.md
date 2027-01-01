---
name: blood-engineering
description: Build, optimize, test, and ship production Blood 0.0.28 systems tools and libraries using hard-won lessons from 435k+ tracked Blood LOC with bpython (204k+ without bpython) across the 23 CLIs and 3 shared libraries of bloodtools v0.7.0.1. Always starts with `blood guide`.
---

# Blood Engineering Skill (Blood 0.0.28)

## Rule #1 — ALWAYS Run `blood guide` First

Before writing or editing a single line of `.blood` or `package.blood`, query the live compiler guide. **Never guess Rust, Zig, or Go syntax.**

```sh
blood guide           # core syntax, 5 laws, workflow, CLI idioms
blood guide std       # compact typed stdlib signature card
blood guide packages  # package.blood, caps, grants, workspaces, dependencies
blood guide ffi       # extern service, C ABI, Ffi.{common,macos,linux,windows}, Ffi.archives
blood guide upgrading # Blood 0.0.28 upgrade order, UPGRADE.md, blood rewrite
blood guide list      # full index of all live compiler guide topics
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

### Upgrading to Blood `0.0.28` (from `0.0.26` / `0.0.27`)

Follow this exact order when migrating a repo from `0.0.26` (or `0.0.27`) to `0.0.28`:

1. **Install `0.0.28`:** run `blood update` and verify `blood --version`.
2. **Update manifests before `blood pkg update`:**
   - **Root `Grant.source` (mandatory since `0.0.27`):** every root `Grant` in `package.blood` and `workspace.blood` now requires `source: .Blood` or `source: .Git { url, path? }`. Because `0.0.28` rejects `Grant` without `source:` while `0.0.26` rejects `Grant` with `source:`, add `source:` by hand first (or drop old `Grant`s and run `BLOOD_TOOLCHAIN=local blood pkg lock` to print replacements) before invoking `blood` on a repo pinned to `toolchain: "0.0.26"`.
   - **`bsqlite` & `sql.sqlite` require `.Random`:** add `.Random` to their `Dep.caps` and any transitive `Grant` (`caps: [.Clock, .Fs, .Random, .Stdio]`).
   - **AWS-LC replaces OpenSSL (`#12067`):** `crypto.openssl` and `tls.openssl` are removed. Replace them with `crypto.awslc` (`allow_ffi: true`) and `tls.awslc` (`allow_ffi: true, caps: [.Fs, .Random]`). Any package directly naming `tls.Tls` or providing a `tls.Tls` layer needs `Dep { name: "tls", source: .Blood, caps: [.Fs] }` (removing any old transitive `Grant` for `tls`).
3. **Update lockfile and run cumulative rewrites:**
   ```sh
   BLOOD_TOOLCHAIN=local blood pkg update
   BLOOD_TOOLCHAIN=local blood rewrite --to 0.0.28 --from 0.0.26
   BLOOD_TOOLCHAIN=local blood rewrite --to 0.0.28 --from 0.0.26 --apply --allow-dirty
   blood check && blood lint && blood test
   ```
   *(From `0.0.27`, omit `BLOOD_TOOLCHAIN=local` and pass `--from 0.0.27`. `blood rewrite --apply` updates `toolchain:` in `package.blood`/`workspace.blood` when clean; bump `.blood-version` and any external pin files manually.)*

Key `0.0.27` + `0.0.28` compiler, stdlib, and package changes:
- **Explicit `tls.Tls` & `crypto.Crypto` + statically linked AWS-LC (`#12067`, `#12110`–`#12139`):** `http`, `tls.io`, `pg`, `sql.pg`, `redis`, `grpc`, `otel.grpc`, and `ui.terminal` require `needs { tls.Tls }`; `jwt`, `pg`, and `sql.pg` require `needs { crypto.Crypto }`. `http.ClientTls` and `tls.UnauditedStore` are removed. Provide `crypto.awslc.{Sys, Live}` and `tls.awslc.{Sys, Live}` (8 prebuilt targets via `Ffi.archives`, zero system OpenSSL; `crypto.awslc` supports Argon2; `tls.awslc` supports TLS 1.3 client + server, no `RsaPssPss*`), `tls.Unaudited`, or fail-closed `tls.Disabled` **once at `main`/`test`**, never inside helpers (`tls.Unaudited` scopes handles per `provide` block). Note: Blood's crypto/TLS packages and bindings remain unaudited pre-alpha — do not use in production.
- **`bsqlite` & `sql.sqlite` (`#11005`, `#11390`, `#12474`):** SQL `random()`/`randomblob()` use per-connection seeded ChaCha20 (failing `bsqlite.Error.UnseededRandom` until seeded); `sql.sqlite.{Open, OpenBytes, Memory, MemoryWith}` require `std.sys.Random`. Adds in-memory `OpenBytes` and required `Sqlite.export_bytes()`; `0.0.28` adds streamed FTS5 token lookup and a bounded tombstone cache. `bsqlite.SqlState` is sealed; `bsqlite.Val.JsonText` indexes the row buffer (use `AggJsonText` for aggregate/temp slices).
- **`std.os.UnixPeer.pid` (`#7499`):** now returns `.Some(pid)` via `LOCAL_PEERPID` on open macOS Unix-domain sockets (previously `.None`). Ignore false-positive `blood rewrite` `.Note` matches on unrelated `.pid()` methods (e.g. `std.sys.Process.pid()`).
- **2-/4-shard incremental `--release` builds (`#12107`) & `Ffi.archives` (`#12066`):** small apps use 2- and 4-shard `Release` tiers to rebuild only the edited slice. `Ffi.archives: [Archive { target, url, sha256 }]` fetches pinned SHA-256-verified `.tar.gz`/`.zip` archives into `v1/pkgs/native/<sha256>/` on demand (allowed under `--read-only-store`; `--frozen`, `--offline`, and `BLOOD_OFFLINE=1` stay strictly offline; prefetch with `blood pkg fetch`).
- **Ownership, FFI & effect tightening:** mutated literal/constant owning locals settle as owned (`let cur = s; cur = "${v}"` from borrowed `s` now requires `let cur = s.clone()`); owned `@interior_mut` rejects implicit acquires/copies; repeat-fill constructors (`Vec.filled`, `slice.new`, `Arena.filled`, `buf.filled`) require `T: std.Clone`; `std.Box` accepts linear types (`<T: ?Discard>`) + `into_inner`; `std.Unsafe` can sit beside sibling providers in one `provide { ... }` block (`#12323`); FFI typed C pointers (`Ptr`, `MutPtr`, `CFn`) require actual `std.ffi` origin (`#12333`); `fork` rejects inner stateful/cleanup-bearing `provide` layers; non-entry `provide` of raw `extern service` must be declared in enclosing `needs`.
- **Store/ABI & silent behavior changes:** `CACHE_FORMAT` is `47` (re-run `blood load .` for local stores), BIR `WIRE_VERSION` is `33`, hot-reload `HOT_LEASE_UNWIND_ABI` is `2` (unchanged between `0.0.27` and `0.0.28`). `http.open_static_file`/`serve_file` return `404` for dot-prefixed segments by default (`dotfiles: .WellKnown` for `/.well-known`, `.Allow` for all); `std.cli.report` exits `1` on non-`BrokenPipe` stdout errors; `yaml.Doc.as_f64` returns `.None` on untagged plain ints; `terminal` decodes legacy LF (`0x0A`) as `Ctrl-J`; `otel` sends default `User-Agent` `OTel-OTLP-Exporter-blood/0.0.28`; `blood lint` checks `unwired_export` in `pkg/` by default and (with `{"lexicon": true}`) flags `Ctx`/`Ctrl`/`Err` suffixes in `banned_knob_name`.
- **Still applies from `0.0.26`:** declare each directly imported package as a direct `Dep` (`#8925`, removing its `Grant`), drop `.to_owned()` on unwrapped scalar `Map.get_view()` hits (`#9371`), and prefer `for item in move outcomes { process(move item)? }` over `@inline std.Vec.drain_with` callbacks when propagating `?`. See the [`0.0.26` upgrade playbook](references/playbook.md) for historical examples.

Run `blood guide upgrading` before migrating, check signatures with `blood show SYM --sig`, and inspect `UPGRADE.md` / `api-diff.txt` in `~/.blood/toolchains/v0.0.28/share/migrations/`.

### Top 17 "Wrong -> Right" Blood `0.0.28` Traps (Fast Compiler-Error Fixes)

| Wrong (Common Guess) | Right (Blood `0.0.28`) | Why |
|---|---|---|
| `let mut x = 0` | `let x = 0` | `let` bindings are mutable by default |
| `push(&mut v, item)` | `v.push(move item)` | Method call + explicit `move`; no `&mut` |
| `if let Some(v) = x` / `std::fs` | `if x is .Some(v)` / `std.sys.Fs` | Dot paths & `is` pattern tests |
| `xs.len` | `xs.len()` | Length is always a method call |
| `provide { std.sys.Host }` in lib fn | Declare `needs { std.sys.Fs }`, provide in `main` | Libraries cannot provide host layers |
| `Grant { via: ["http", "tls"], caps: [.Fs] }` | `Grant { via: ["http", "tls"], source: .Blood, caps: [.Fs] }` | Root `Grant` requires `source:` (`.Blood` or `.Git`) since `0.0.27` |
| `crypto.openssl` / `tls.openssl` / `http.ClientTls` | `crypto.awslc` / `tls.awslc` + `needs { tls.Tls }` (or `tls.Disabled`) | OpenSSL backends and `http.ClientTls` are removed; provide `tls.Tls` once at `main`/`test` |
| `Dep { name: "bsqlite", caps: [.Clock, .Fs, .Stdio] }` | Include `.Random` in `Dep.caps` (and `Grant`) + `std.sys.Random` | `bsqlite` / `sql.sqlite` seed per-connection ChaCha20 randomness (`0.0.27`+) |
| `let cur = borrowed_s; cur = "${v}"` | `let cur = borrowed_s.clone(); cur = "${v}"` | Mutated/interpolated owning locals now settle as owned (`0.0.27`+) |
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

## Hard-Won Blood `0.0.28` Engineering Laws (435k+ Tracked Blood LOC with `bpython`; 204k+ Without `bpython`)

### 1. Compiler OOM Guard (`<= 450` Lines & Minimal `needs`)
- **Keep new or edited functions `<= 450` lines with minimal `needs`** (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files) and **trim unused `needs { ... }` effect rows**.
- Giant `800+` line dispatchers/handlers with wide effect sets can cause cold `--release` builds to spike past **`40 GiB` RSS** (`41.7 GiB` observed in production).
- Splitting monolithic dispatchers into focused sub-functions with narrow `needs` cut that cold release build to **`2.90 GiB` RSS and `< 30 s`**. Plan for **`< 4 GiB`**: the largest suite builds peak at about `3.75 GiB` (`bbrain`) and `3.68 GiB` (`btest`). Blood `0.0.27`+ also adds **2- and 4-shard incremental `--release` builds** for small apps so edits rebuild only the affected slice.
- Spot oversized/complex functions with `blood map --hotspots` and inspect signatures with `blood map --sig` (both run inside a Blood package).

### 2. Capability & `provide` Boundary Law
- **Library packages must NEVER `provide { std.sys.Host }` or `PoolTasks` inside exported functions.**
- Keep `provide { std.sys.Host }` strictly at the binary entrypoint (`main.blood`) and inside unit `test` blocks. Provide `tls.Tls` and `crypto.Crypto` layers (`tls.awslc.{Sys, Live}`, `crypto.awslc.{Sys, Live}`, `tls.Unaudited`, or `tls.Disabled`) once at `main`/tests and thread `needs { tls.Tls }` / `needs { crypto.Crypto }` through helpers.
- Declare minimal `caps` / `grants` in `package.blood` (`Dep { name, source, caps }` and root `Grant { via, source, caps }`) so every package's authority is explicit and auditable. `std.Unsafe` may sit beside sibling providers in the same `provide { ... }` block (`0.0.28`), while `fork` rejects inner stateful or cleanup-bearing `provide` layers (`0.0.27`+).

### 3. Systems, FFI & Cross-OS Gotchas (macOS `arm64` + Linux `x86_64`)
- **Symlinked binaries:** Always use `std.sys.Fs.stat_follow_os(std.path.OsPath.from_str(bin_path))?` when inspecting or resolving symlinked executables, multi-call dispatchers, or installed shims. Warning: plain `std.sys.Fs.stat` ALSO behaves like `lstat` (it does not follow symlinks).
- **Unix-domain peer PID:** `std.os.UnixPeer.pid` returns `.Some(pid)` via `LOCAL_PEERPID` on open macOS Unix-domain sockets (`0.0.27`+) as well as Linux `SO_PEERCRED` (`.None` if the peer has already closed its end).
- **64 KB pipe deadlock (`git cat-file --batch`):** Both macOS and Linux default pipes buffer `64 KB`. Writing large batches synchronously to a child's `stdin` before draining `stdout` deadlocks. Always send **`<= 32 KB`**, then drain `stdout` before writing the next batch.
- **Target-scoped FFI link blocks & prebuilt archives:** Split Darwin (`macos: Link`) and Linux (`linux: Link`) libraries cleanly in `package.blood` (`Ffi { symbols, common: Link, macos: Link, linux: Link, windows: Link, archives: [...] }`) — e.g. `ncurses`/`panel` + Homebrew `-I`/`-L`/`-Wl,-rpath` on macOS vs `ncursesw`/`panelw`/`tinfo` on Linux. Guard OS-specific C shims with `#ifdef __APPLE__`. Use `Ffi.archives` (`[Archive { target, url, sha256 }]`) for pinned, SHA-256-verified static archives cached in `v1/pkgs/native/<sha256>/` (prefetch with `blood pkg fetch` for offline builds). Typed C pointers (`Ptr`, `MutPtr`, `CFn`) in FFI signatures must come from `std.ffi`.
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

### 5. Dogfooding Loop — 23 CLIs + 3 shared libraries

Use `bprep --tier edit --json` after an edit and `bprep --base main --json` before a commit. V07 targets < 1.0 s cold. The 100-file example takes about 7 ms cold and 6 ms warm. For V09, run `bprove --base HEAD --json -- blood test` from a Blood package with an uncommitted fix. It runs the same command against a copy-on-write base and the current checkout. Match `reviewed_tree_hash` with `head_tree_hash`. The < 1.0 s target covers proof overhead on small trees. Large checkouts and the test itself can take longer.

Use `bloodtools gate --repo . --json` for the commit checks. Select `--tier edit` or `--tier release` to change the scope. Run `blood map --hotspots --in .` inside the package. A missing stock runner can produce exit 78. Treat it as no verdict. In a renamed checkout use `bloodtools upgrade-check --boat --only btest --map my-btest-fork=btest --dry-run`. Repeat `--map` for other repositories. The dry run starts no sandbox.

The V06 index in `bsafe.index` serves bbrain, bcode, bedit, bsynth, blint, btest and bprep. Use `bbrain` 2.0.0 (`map`/`onboard`, `ask`, `list`, `query`, `dupes`, `callers`, `can-delete`, `trace`, `impact`; 10 MCP tools, `0.55 ms` internal MCP query) to explore and follow references across stacks. `btest` 2.0.1 (`48/48` torture, `50/50` mutate-check) adds `--max-pool-rss-mb auto` (70% automatic RSS throttle + 500 MiB Python/Vitest / 1536 MiB Blood default), `--vitest --changed-from`, `--strict-markers`/`--strict`, `session.exitstatus`, synchronous PGID signal cleanup, migrated PostgreSQL templates, `--repeat`, `--until-fail`, `--bench` and `diff-runs`. `bguard` 3.5.0 (`v3.5.1` hardening, `97/97` torture) adds F71 typed matchers and `--always-policy-file`, targeting 10 µs p50 on its hot path.

Use `bgit` 2.8.0 (`v2.8.1` hardening, beats Git 10/10 at 24k refs) directly for `trial-merge`, `amend`, `reset --soft`, `stash` and `branch --prune-merged`. The Git shim checks `ls-files`, `for-each-ref`, `worktree list --porcelain`, combined status flags, config reads, revision queries and two-file diffs. The live replay target is 85% Blood answers with matching output and exit status.

Set `BLOODTOOLS_TRACE_ID=run-42` on related commands. Run `bloodtools stats --trace-id run-42 --by-trace --cold-only --sla-ms 1000`. Use `--warm-only` separately. Only explicit cold samples below the threshold count as compliant. `expected_miss` stays out of errors. `--by-cmd` separates pytest, unittest, venv routes, scripts, inline code and other modules. Keep venv launcher paths intact. Never retry a started test on exit 2 or 78.

Use `bloodtools guide --for-task test|edit|blood|pr|preflight|prove|all` with one task and optional `--json`. Start with the relevant card. Use `bloodtools facts --json` or `bloodtools doctor --harness` for the 23 version and health checks, pin alignment, active links, bpython capabilities, standard library imports and CLI/MCP contracts. Both accept `--pin FILE` and check `./config/bloodtools-pin.json` by default.

Keep new and edited functions at 450 lines or fewer. Only btest’s own top-level functions have a mechanical 500-line check. Use `bsafe.fixture.write_fixture_text`, `write_fixture_bytes` or `write_fixture_tree` for disposable test data. These helpers skip fsync. Keep durable writes for production data. Run `blint check --repo . --pack blood` from the package. Compiler advice counts as a finding even when `blood lint` exits 0.

Use `bloodtools stats --since 24h --until 5m --by-provider --by-session --by-day --by-outcome` for one inclusive window. With btelemetry 0.4.0, unrestricted groups reconcile to totals. `--top N` limits displayed rows and keeps the newest UTC days. Check routing with `bloodtools shim explain -- git status`. Set `BLOODTOOLS_SHIM_RECEIPT=1` for one JSON line on stderr with the predicted engine, actual engine and a fixed reason.

`bloodtools 0.7.0` (`v0.7.0.1` release), `bprep 0.1.0` (`20/20` tests, `18/18` torture), `bprove 0.1.0` (`34/34` tests, `20/20` torture), `bgit 2.8.0` (`v2.8.1`), `bcode 2.8.0` (`v2.8.1`), `bbrain 2.0.0`, `btest 2.0.1`, `bguard 3.5.0` (`v3.5.1`), `bdiff-live 1.8.0` (`v1.8.1`), `bsynth 1.8.0`, `bedit 1.3.0` (`v1.3.1`), `blint 2.8.0`, `bcomp 1.8.0` (`v1.8.1`), `bcloud 2.8.0` (`v2.8.1`), `bsap 2.8.0`, `bjq 1.3.0`, `bview 1.8.0` (`v1.8.1`), `broute 1.7.0`, `bssh 1.7.0`, `bmerge 1.7.0`, `bproxy 1.2.0` (`v1.2.1`), `bsandbox 1.2.0`, `bpython 0.2.0`, `bsafe 0.4.1`, `btelemetry 0.4.1`, `bcow 0.3.0`. The bpython runtime is by [Jeff Garzik](https://github.com/jgarzik/bpython) (MIT).

Use `bloodtools guide` in any directory for 22 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
`bproxy 1.2.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.2.0` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

`bguard v3.5.0` checks commands across seven providers. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.

Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.

Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks. `btest` caught `50/50` mutations.

`bssh` adds Paste to the first mobile keybar and `--background` to macOS service installs. `bcomp` redacts tokens even in short, non-verbatim output. `blint review --diff -` reads stdin. `btest --version` prints the release version. Subcommand help exits 0 in `bguard`, `blint` and `btest`.

Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts. `bguard 3.5.0` runs hooks directly with `bguard hook --provider claude --policy-dir DIR`. `broute 1.7.0` collects `quota --live` and returns compact picks (682 B in the warm benchmark). `btest` detects `.venv`, simulates pgvector and row-level security (RLS), and runs native `psycopg` over TCP.
Actively use the installed native `bloodtools` binaries while developing Blood & polyglot repos:
- **`bgit` v2.8.1** — Read history, stage files with add, commit and merge trees natively (beats Git 10/10 at 24k refs). Missing targets exit 2. Use the same engine as a library, CLI or .bext extension. Try `bgit --json log --limit 5` or `bgit diff --stat`.
- **`bcode` v2.8.1** (`73/73` torture, v10 index) — Read, search, glob, outline and pack source files. The MCP server exposes code_pack and checks arguments strictly. Repeat `-g` to combine globs. A regex scan that runs out of budget fails instead of returning part of the matches. Try `bcode outline README.md --json`.
- **`bsap` v2.8.0** — Claim warm Git worktrees with APFS or Linux FICLONE copy-on-write clones. MIT fork of rtzll/sap. Try `bsap list . --branch main --limit 5 --json`.
- **`blint` v2.8.0** (`57/57` torture) — Review changes before a PR, with `blint explain <RULE>`, `blint check --pack vue|ts|python|blood|docs`, `blint fix` (guarded console autofix), and `blint review --base ...` cross-file broken reference detection (including wildcard `export *` barrels) plus SARIF 2.1.0. Try `blint review --base main --format sarif` or `blint explain VUE_ICON_BUTTON_A11Y`.
- **`bguard` v3.5.1** (`97/97` torture) — Check PreToolUse events across seven providers. Inspect nested commands without executing them. Try `bguard explain --cmd 'git status' --json`.
- **`bcloud` v2.8.1** (`13` MCP tools, `50 ms` on 320 Bicep files) — Inspect PostgreSQL, Docker, Bicep and .env files from the CLI or MCP. PostgreSQL uses SCRAM and traces view columns to base tables for redaction. Try `bcloud bicep audit .`.
- **`bedit` v1.3.1** (`447 MiB/s`, `59/59` torture, displaced-original write preservation) — Create files atomically. Edit exact text, line ranges or one symbol, or many files in one all-or-nothing batch. Try `bedit replace a.txt --old x --new y --dry-run`, `bedit create notes.md --content '# Notes'` or `bedit mcp`. Pass `root` on an MCP call to work in a linked worktree.
- **`bjq` v1.3.0** — Query JSON, JSONL, TOML and YAML with the jq language, edit in place with `-i` and print a file’s shape with `bjq --schema FILE`.
- **Shared libraries** — `bsafe` v0.4.1 (`1,320/1,320` streaming parity, `329 MiB/s`) provides the `.Fs`-only secret fence, pinned reader, V06 `bsafe.index`, and redactor. `bcow` v0.3.0 provides APFS and Linux copy-on-write cloning through a small C11 shim. `btelemetry` v0.4.1 records local CLI usage. All three are source dependencies. Use `bloodtools stats --by-project` to see totals, with the Blood and fallback share of the shims, and `BLOODTOOLS_TELEMETRY=0` to disable recording.
- **`bbrain 2.0.0`** — `< 5 ms` offline symbol & commit radar (`0.55 ms` internal MCP query across 10 MCP tools: `bbrain_ask`, `bbrain_map`, `bbrain_list`, `bbrain_query`, `bbrain_dupes`, `bbrain_callers`, `bbrain_trace`, `bbrain_impact`, `bbrain_can_delete`, `bbrain_investigate`), with `bbrain map`/`onboard` (polyglot architecture overview, `--max`), `bbrain ask` (natural-language routing with confidence & Explore deeper), `bbrain list` (structured inventory: routes, tables, cli, auth, env, jobs, tests), `< 50 ms` git-watermark refresh (`--full`), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, `REMOVED` detection, and native `~/` expansion. The first query indexes the repository. Linked worktrees share one index:
  ```sh
  bbrain map --max 25                   # instant polyglot architecture map (alias: onboard)
  bbrain ask "how does auth work?"      # natural-language routing + connected flow
  bbrain list routes --missing-auth     # exact structured repo inventory
  bbrain query "<symbol or concept>"    # in a repository, no flags needed
  bbrain callers parse_header --json    # complete paginated callers + edge evidence
  bbrain can-delete legacy_helper --json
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
- **`bcomp` v1.8.1** — `57 µs` output compressor (`0.35 ms` warm pack, streaming multiline redaction) with native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`), `--session <id>` delta (`-98.7%`), `pack --slices`, and NDJSON/NUL bypass (`bcomp run -- <cmd>` compresses by default even in non-TTY agent shells — use `--raw` / `--verbatim` for raw output):
  ```sh
  bcomp run --session s1 -- blood test
  bcomp pack --repo . --task "<short task>" --slices --json
  ```
  `bcomp run` passes output through verbatim when stdout is valid JSON, NDJSON, NUL-delimited, or uses `--json`/`--porcelain`; `--force-compress` turns that off. RAM is capped at 32 MiB per stream (`--max-capture-bytes N`). With a read-only `TMPDIR` it skips the raw log and keeps the exit code.
- **`btest 2.0.1`** (`48/48` torture + `50/50` mutate-check, with `--lf`, `--ff`, `--bisect-order`, `affected --explain`, `--max-pool-rss-mb auto` 70% automatic RSS throttle + 500 MiB Python/Vitest / 1536 MiB Blood default, `--vitest --changed-from`, `--strict-markers`/`--strict`, `session.exitstatus`, and synchronous PGID signal cleanup) — zero-subprocess Python, `pytest`, Stage 7B persistent `bpython` worker pool + pure-Blood `bpy_pg` bridge (`--pg-pool`, `--pg-tx-rollback`), `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>`, `--progress-jsonl`, `cache merge`, Blood package (`btest run --blood-pkg`), AOT, `--chaos`, `--strict-blood` / `--no-fallback`, `--flake-check` / `--flake-strict` / `--flake-only`, and `--compact` (`-89%` to `-97%`):
  ```sh
  btest pytest tests/ --cache-shared --changed-from main --max-pool-rss-mb auto --progress-jsonl --compact
  btest run --vitest --changed-from main --jobs auto --compact
  btest cache merge --from shard1.db --from shard2.db --to shared.db
  btest run --blood-pkg . --flake-check
  ```
- **`bsynth 1.8.0`** (`34/34` torture) — `41.5M lines/s` @ `7.0 MiB` peak RSS static + chaos prover for race, lock, TOCTOU, and crash hazards, with `bsynth explain <HAZARD>`, compound fencing guards, Go/Rust arbitrary-receiver lock-order inversion, whole-file default `pr-check`, opt-in `--changed-lines-only`, `STALE_ASYNC_RESPONSE` for web code that applies late responses, automatic `--base` detection, and audited non-CRITICAL `# bsynth-ok: <reason>` suppressions (`bsynth scan` exits `1` on any hazard including `HIGH`):
  ```sh
  bsynth scan --repo . --json
  bsynth pr-check --repo . --prove --sarif
  bsynth explain LOCK_ORDER_INVERSION
  ```
- **`bdiff-live 1.8.1`** — real-time collision check across parallel worktrees (`24.6×` cached, `0.12 ms` cached `--alerts-dir` path / `~20 ms` live with `--repo`), file/dir ancestor conflicts, `export-active --json`, `--merge-remote`, `MIGRATION_COLLISION`, and extended `MANIFEST_CONTENTION`:
  ```sh
  bdiff-live export-active --repo . --json > host-a.json
  bdiff-live claim-check --files src/foo.blood --repo . --merge-remote host-a.json --json
  bdiff-live scan --repo . --active-only --json   # the default: skip worktrees idle for 7 days (--include-stale for all)
  ```
  `claim-check` exits `0` even with conflicts, so read `matches[]`. It exits `2` when `--repo` is missing or git cannot scan it.
- **`bmerge`** — `47 ms` speculative batch merge-train & parallel `O(log N)` bisect with `--overlap-strategy split` (transitive `--depends`), `--branch-meta` trailers, `verify-remote` CAS, and `rollback --sync-worktree` + linked worktree check:
  ```sh
  receipt=$(mktemp)
  bmerge plan --repo . --base main --branches b1,b2 --overlap-strategy split --depends b2:b1 --branch-meta --gate-cmd "blood test" --jobs 4 --receipt "$receipt" --json
  bmerge verify-remote --repo . --receipt "$receipt" --json && bmerge apply --repo . --receipt "$receipt" --sync-worktree --json
  ```
  Without `--sync-worktree`, `apply` and `rollback` refuse a checked-out base (`REFUSED_WORKTREE`, exit `1`) and check linked worktrees. `plan` and `bisect` retry a failing gate once; `--retry-failed N` changes that, `0` disables it. `--rollback-ref` must be under `refs/bmerge/rollback/`.
- **`bview 1.8.1`** (`47.5 ms` warm check, `56/56` torture) — invisible headless Chrome visual + WCAG 2.1 A11y + slow-API + load-test QA with self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diff, and slim `5.9 KB` MCP `tools/list`:
  ```sh
  bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --baseline --diff-only --a11y --json
  bview doctor --cleanup --json
  ```
- **`bssh 1.7.0`** — `39 µs` encrypted remote exec, `0.49 ms` PTY resume, `known_hosts` TOFU, `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all`, non-TTY `stdin` EOF, `--policy <toml>` (`exit 77`), outbound phone relay / Face ID Passkey, and zero-bloat Red & Black Web/PWA UI:
  ```sh
  bssh exec <host> --cwd <repo> --timeout 5m -- sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; blood check && blood test'
  bssh offload <host> --back --policy ./bssh.toml -- cargo test
  ```
  `--timeout` (`500ms`, `30s`, `5m`, `1h`) stops the remote process group and exits `124`; `--policy <toml>` denies disallowed commands with exit `77`.
- **`broute 1.7.0`** — `3.59 ms` warm CLI / `0.494 ms` MCP (`453 µs` cached pick), `broute pick --explain`, `plan`, `doctor`, `matrix`, `sync-telemetry`, schema 10 quota cache (4096 msg-ID dedup, rolling 5h/7d expiry, cold 429 enforcement), pure-quality skill routing (0% cost penalty), multi-account failover, T3 SQLite + outcomes snapshot, per-account pooling, `claude-fable-*` exclusion, `quota --remote`, burn-rate ETA, and stuck-agent spin detection:
  ```sh
  broute pick --live-quota --task "code" --explain --json
  broute plan --tasks "api auth|ui form|sql index" --with-qa
  broute doctor --json && broute matrix --compact --json
  broute spin-check --hours 2 --json
  broute quota --live --json
  broute watch --live
  broute quota --remote <host> --json
  ```
  For live usage, write a schema 1 snapshot with `quota --live --out PATH` and select it with `pick --usage-snapshot PATH`. Offline estimates use local transcripts through an incremental schema 10 cache (mode `0600`, 4096 msg-ID dedup, rolling 5h/7d expiry, cold 429 enforcement; move it with `--cache PATH`, skip it with `--no-cache`). `--pin-model ID` keeps a model that broute would drop as superseded.
- **`bpython 0.2.0`** by **Jeff Garzik** ([jgarzik/bpython](https://github.com/jgarzik/bpython), MIT) — free-threaded (no-GIL) pure-Blood Python 3.12 interpreter (`10.76×` 4-thread / `9.66×` int / `3.77×` startup / `3.47×` float / `2.31×` JSON vs CPython 3.12, `493/493` unit tests) & persistent `--btest-worker` (zero CPython):
  ```sh
  bpython script.py
  bpython --btest-worker
  ```
  It comes with the suite. Its library lies in `share/bloodtools/bpython/stdlib` beside the `bin` folder: `bpython --version` works without it, `import json` does not. `bloodtools doctor` checks the import. It has no `ctypes` and loads no CPython C extensions.
- **`bproxy 1.2.1`** — transparent HTTP/SSE (`4,144 req/s`, `67k` ordered FIFO, `7–19 µs` overhead) & MCP stdio (`1 µs`) flight recorder, secret scrubber (`22/22`), loop circuit breaker, offline byte-for-byte replay, and atomic `0600` schema-1 quota feed into `broute` (`BPROXY_OFF=1`: `mcp` passes through, `http` exits `78`).
- **`bsandbox 1.2.0`** — dual-OS kernel sandbox (**macOS Seatbelt** + **Linux Landlock ABI v4 + BPF seccomp**) behind one unified CLI & TOML policy (`1.13 ms` Linux startup, `2.6 MiB` RSS; `BSANDBOX_OFF=1` exits `78` fail-closed).
- **`bloodtools`** — unified hub CLI with warm `< 1 ms` `bloodtools versions --json`, compact `bloodtools guide`, `doctor [--pin FILE]`, `shims enable|disable|status` (drop-in `git`, `pytest`, `rg`, `jq`, `grep` and `python3`), `shim explain`, `stats`, `list --json`, `pack` / `pack compare` / `unpack` / `verify`, `install-links`, `mcp-config`, and for maintainers `upgrade-check --boat` and `ship --boat`:
  ```sh
  bloodtools guide
  bloodtools versions --json
  bloodtools doctor --pin config/bloodtools-pin.json
  bloodtools shim explain -- grep -n main src/main.c     # Blood or the real tool, and why. Runs nothing
  bloodtools stats --since 24h --by-cmd --top 10         # also --errors-only --by-error, --by-model, --by-account
  bloodtools upgrade-check --boat --only bjq --dry-run   # Linux check, lint and test in Boat sandboxes
  ```
  **When you change a shim,** compare it with the real tool: both streams, the exit status and, for `git add`, the staged object IDs. An answer that may differ belongs to the real tool. `cli/shims_e2e.sh` checks the routes in a scratch directory and runs the matrix of `cli/shims_parity.sh`. In-process `grep` and `rg` read files only through the fence of `bsafe` and replay every byte of a pipe that they give up. On bgit exit 2 or 4, discard both streams and retry `rev-parse` silently with Git. For `init` and `add`, those exits require empty stdout to retry. Fence refusals and `rev-parse` exits 1 and 128 are final. Keep the venv symlink at every depth. Each fallback is one row with a constant reason, never an argument or a path. `BLOODTOOLS_SHIMS_OFF=1` bypasses all shims, and `BLOODTOOLS_SHIM_GIT=0`, `_GREP=0`, `_JQ=0` and `_PYTHON=0` one each.
  Pin a release download with `install.sh --sha256 HEX` (or `BLOODTOOLS_SHA256`). A pin disables source builds.
  Run `bloodtools update --check --json` before `bloodtools update`. The updater always checks `SHA256SUMS` and also requires a match for any `--sha256 HEX` pin.
  The hub includes `bloodtools sync --pin bloodtools-pin.json --check --json`. Add `--host NAME` or `--all` to check remotes, then omit `--check` to apply the verified pin. See the [pin format](../../README.md#sync-a-pinned-release-across-hosts).

### 6. Extra Blood `0.0.28` Habits, Optimization Patterns & Agent-First CLI Contract
- **Linear resources (`linear struct`):** Always pass `move x` explicitly and consume/close on every branch (e.g. sockets, `PgConn`, `tls.Server`, file descriptors). `std.Box` supports linear types (`<T: ?Discard>`) with `std.Box.into_inner` (`0.0.27`+).
- **Separate pure logic from host I/O:** Keep parsing, diffing, scoring, and HTML/JSON rendering free of `needs { std.sys.Fs, std.sys.Net }` so `blood test` runs in milliseconds.
- **Zero force pushes:** On non-fast-forward remote updates, run `git pull --rebase origin main` and push cleanly.
- **Blood `0.0.26` -> `0.0.28` compiler/FFI lessons:**
  - Declare direct `Dep` edges whenever importing a transitive package (`#8925`), remove redundant `Grant` rows for direct deps, and add `source: .Blood` (or `.Git { url, path? }`) to every remaining root `Grant`.
  - Add `.Random` to `bsqlite`/`sql.sqlite` `Dep.caps` and `Grant`s, and provide `std.sys.Random` for `Open`/`OpenBytes`/`Memory`/`MemoryWith`. Take advantage of `bsqlite`'s `0.0.28` streamed FTS5 lookup and `OpenBytes`/`export_bytes` for in-memory snapshots.
  - Replace removed `crypto.openssl`/`tls.openssl` with `crypto.awslc`/`tls.awslc`, and wire `needs { tls.Tls }` / `needs { crypto.Crypto }` once at `main`/`test`.
  - Drop `.to_owned()` on scalar `Map.get_view()` hits (`#9371` peels `i64`/`u64`/`f32`/`f64` automatically), and clone borrowed `str` locals before reassigning mutated/interpolated strings (`0.0.27`+).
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
4. **Hazard scan (zero findings):** `bsynth scan --repo . --json` (`0` race/lock/TOCTOU/crash hazards)
5. **Adversarial torture suite:** run the repo's `<tool> torture-check --all` *(where available — `broute` and `bloodtools` use `blood test` + E2E checks)* (only `btest`'s torture suite checks function length mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files)
6. **Dual-platform verification (macOS `arm64` + Boat Linux `x86_64`):** verify build, `blood check && blood lint && blood test`, and torture suite on both Apple Silicon macOS and Linux `x86_64` via the **`blood-linux-028`** Boat snapshot (Blood `0.0.28` toolchain). For a suite repository, `bloodtools upgrade-check --boat --only NAME` runs check, lint and test there and deletes the sandbox.
7. **Real-repo / workload stress test:** verify latency, correctness, and zero leaked processes on real targets
8. **Cold release build check:** time `blood build --release` and confirm peak RSS (`< 4 GiB`) and build wall time (`< 30 s`)
9. **Public-repo zero-PII hygiene check:** confirm zero personal home directory paths, zero private IPs, zero private client/repo names, zero tokens/keys, and never modify `logo/` or `LICENSE`.
