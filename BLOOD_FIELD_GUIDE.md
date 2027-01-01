# Blood `0.0.30` Field Guide

> **Rule #1 — Start with `blood guide`, `blood show`, and `blood map` every time.**
> Before writing a single line of Blood code, run `blood guide`, `blood guide std`, `blood guide packages`, `blood guide ffi`, and `blood guide list` — plus `blood show <symbol>`, `blood map --sig` (signatures), and `blood map --hotspots` (oversized/complex functions) from inside a Blood package. Never guess Rust, Zig, or Go syntax.

This field guide distills engineering lessons from building **435k+ tracked Blood LOC with `bpython` (`204k+` without `bpython`)** in the [`bloodtools`](https://bloodtools.bloodpkgs.org/) suite. The suite includes 23 Blood CLIs (the hub plus 22 commands) and 3 shared libraries across 24 public repositories. `v0.7.0` ships `bprep 0.1.0`, `bprove 0.1.0`, `btest 2.0.0`, `bguard 3.5.0`, `bgit 2.8.0`, `bcode 2.8.0`, `bsap 2.8.0`, `blint 2.8.0`, `bcloud 2.8.0`, `bssh 1.7.0`, `broute 1.7.0`, `bview 1.8.0`, `bbrain 2.0.0`, `bsynth 1.8.0`, `bcomp 1.8.0`, `bdiff-live 1.8.0`, `bmerge 1.7.0`, `bedit 1.3.0`, `bjq 1.3.0`, `bproxy 1.2.0`, `bsandbox 1.2.0` and `bpython 0.2.0`, the Python 3.12 runtime by [Jeff Garzik](https://github.com/jgarzik/bpython) (MIT). `bsafe 0.4.0`, `bcow 0.3.0` and `btelemetry 0.4.0` are source dependencies. Run `bloodtools stats --by-project` for local usage.

Use `bprep --tier edit --json` after an edit and `bprep --base main --json` before a commit. V07 targets < 1.0 s cold. The 100-file example takes about 7 ms cold and 6 ms warm. For V09, run `bprove --base HEAD --json -- blood test` from a Blood package with an uncommitted fix. It runs the same command against a copy-on-write base and the current checkout. Match `reviewed_tree_hash` with `head_tree_hash`. The < 1.0 s target covers proof overhead on small trees. Large checkouts and the test itself can take longer.

Use `bloodtools gate --repo . --json` for the commit checks. Select `--tier edit` or `--tier release` to change the scope. Run `blood map --hotspots --in .` inside the package. A missing stock runner can produce exit 78. Treat it as no verdict. In a renamed checkout use `bloodtools upgrade-check --boat --only btest --map my-btest-fork=btest --dry-run`. Repeat `--map` for other repositories. The dry run starts no sandbox.

The V06 index in `bsafe.index` serves bbrain, bcode, bedit, bsynth, blint, btest and bprep. Use `bbrain` 2.0.0 `callers`, `can-delete`, `trace` and `impact` to follow references across stacks. `btest` 2.0.0 uses RAM-aware `--jobs auto`, a 1536 MiB default for `--blood-pkg`, Vitest 3/4/5, migrated PostgreSQL templates, `--repeat`, `--until-fail`, `--bench` and `diff-runs`. `bguard` 3.5.0 adds F71 typed matchers and `--always-policy-file`. Its hot path targets 10 µs p50.

Use `bgit` 2.8.0 directly for `trial-merge`, `amend`, `reset --soft`, `stash` and `branch --prune-merged`. The Git shim checks `ls-files`, `for-each-ref`, `worktree list --porcelain`, combined status flags, config reads, revision queries and two-file diffs. The live replay target is 85% Blood answers with matching output and exit status.

Set `BLOODTOOLS_TRACE_ID=run-42` on related commands. Run `bloodtools stats --trace-id run-42 --by-trace --cold-only --sla-ms 1000`. Use `--warm-only` separately. Only explicit cold samples below the threshold count as compliant. `expected_miss` stays out of errors. `--by-cmd` separates pytest, unittest, venv routes, scripts, inline code and other modules. Keep venv launcher paths intact. Never retry a started test on exit 2 or 78.

Use `bloodtools guide --for-task test|edit|blood|pr|preflight|prove|all` with one task and optional `--json`. Start with the relevant card. Use `bloodtools facts --json` or `bloodtools doctor --harness` for the 23 version and health checks, pin alignment, active links, bpython capabilities, standard library imports and CLI/MCP contracts. Both accept `--pin FILE` and check `./config/bloodtools-pin.json` by default.

Keep new and edited functions at 450 lines or fewer. Only btest’s own top-level functions have a mechanical 500-line check. Use `bsafe.fixture.write_fixture_text`, `write_fixture_bytes` or `write_fixture_tree` for disposable test data. These helpers skip fsync. Keep durable writes for production data. Run `blint check --repo . --pack blood` from the package. Compiler advice counts as a finding even when `blood lint` exits 0.

Use `bloodtools stats --since 24h --until 5m --by-provider --by-session --by-day --by-outcome` for one inclusive window. With btelemetry 0.4.0, unrestricted groups reconcile to totals. `--top N` limits displayed rows and keeps the newest UTC days. Check routing with `bloodtools shim explain -- git status`. Set `BLOODTOOLS_SHIM_RECEIPT=1` for one JSON line on stderr with the predicted engine, actual engine and a fixed reason.

Use `bloodtools guide` in any directory for 22 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
`bproxy 1.2.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.2.0` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

`bguard v3.5.0` checks commands across seven providers. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.

Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.

Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks. `btest` caught `50/50` mutations.

`bssh` adds Paste to the first mobile keybar and `--background` to macOS service installs. `bcomp` redacts tokens even in short, non-verbatim output. `blint review --diff -` reads stdin. `btest --version` prints the release version. Subcommand help exits 0 in `bguard`, `blint` and `btest`.

Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts. `bguard 3.5.0` runs hooks directly with `bguard hook --provider claude --policy-dir DIR`. `broute 1.7.0` collects `quota --live` and returns compact picks (682 B in the warm benchmark). `btest` detects `.venv`, simulates pgvector and row-level security (RLS), and runs native `psycopg` over TCP.

---

## 1. Always Query `blood guide` First

Blood `0.0.30` has deliberate, cohesive ergonomics that differ from Rust and Zig in small but crucial ways:

| Concept | Blood `0.0.30` | Common Guess (Wrong) |
|---|---|---|
| Mutable local | `let x = 0` (`let` is mutable by default) | `let mut x = 0` |
| Call-site mutability | `v.push(move item)` | `push(&mut v, item)` |
| Slice/Vec/str length | `xs.len()` | `xs.len` |
| Namespace / enum path | `std.sys.Fs` / `.Some(v)` | `std::fs` / `Option::Some(v)` |
| Pattern test | `if x is .Some(v)` | `if let Some(v) = x` |
| Effects & errors | `fn f() -> T needs { S } fails { E }` | `fn f() -> Result<T, E>` |
| Error propagation | `?`, `??`, `try { ... } catch { ... }` | `try!`, `.unwrap()` |

Five more traps that the syntax guide does not warn about, each of which still holds in `0.0.30`:

- **`std.sys.Stat` has `.len`, not `.size`.** It is a field, so write `std.sys.Fs.stat(p)?.len` without a call.
- **`TempDir` is linear and `join` can fail.** Write `defer std.r#test.TempDir.close(move tmp)?` right after you create it, and `tmp.join("a")?` with the `?`.
- **`Vec` literals move their elements.** After `["cat", path]`, `path` is gone (`use_after_move`). Write `path.clone()` if you need it later.
- **`catch { _ => false }` trips the `silent_catch` lint.** Name the failures you expect (`std.sys.IoError { .. } => false`), or pass the rest on with `_ => ?`.
- **Proxied commands print nothing by default.** `std.sys.argv_command` drops stdout and captures stderr, and `std.sys.command` captures both. `run_status` returns the captured text but does not print it. Set `cmd.stdout = .Inherit` and `cmd.stderr = .Inherit` for fallbacks and interactive commands.

Make `blood guide` the very first line of every `AGENTS.md`, `CLAUDE.md`, and skill file. Humans and AI agents alike stop hitting syntax churn the moment they read `blood guide std` instead of guessing.

---

### Upgrading to Blood `0.0.30`

Run `blood guide upgrading` first. The [agent skill](skills/blood-engineering/SKILL.md) has the full order. Two changes since `0.0.27` stop almost every build:

- **Grants name a source.** Each root `Grant` in `package.blood` needs `source: .Blood` or `source: .Git { … }`.
- **A capability that a package uses has to be declared by it.** A library whose dependency needs `.Scheduler` or `.Random` lists it in `Dep.caps`. Otherwise it builds alone and fails in the package that imports it. Test a library through a consumer.

From `0.0.26` and older, these also apply:

- **Direct imports (#8925).** Declare each imported package as a direct `Dep` in `package.blood`, even if another dependency already pulls it in. Move the required capabilities to `Dep.caps` and remove any `Grant` for that target. Keep grants for transitive packages that still need them. Run `blood pkg lock` and review the diff.
- **Scalar views (#9371).** `Map.get_view(key)` still returns an option. When a pattern, `??` or `?` unwraps a scalar view, the result is the scalar. For `i64`, `u64`, `f64` and `f32`, use `.Some(v) => v`. Drop `.to_owned()` there. A string view still borrows its storage.
- **Fallible loops.** When the body propagates a failure with `?`, prefer `for item in move outcomes { process(move item)? }` over a callback passed to `@inline std.Vec.drain_with`. The loop owns each item and gives the failure a direct path out of the enclosing function.

## 2. The Compiler OOM Guard: Keep Functions `<= 450` Lines & Trim `needs`

The single highest-leverage compiler lesson from scaling Blood past 200k LOC:

- **Monolithic dispatchers blow up cold release RAM.** An `800+` line function carrying a wide `needs { ... }` effect row caused a cold `blood build --release` to spike to **`41.7 GiB` peak RSS** and risk OOM on laptops and CI runners.
- **Splitting fixes it dramatically.** Keep new or edited functions `<= 450` lines with minimal `needs` (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files). Breaking large command dispatchers, parsers, and HTML/protocol builders into focused sub-functions cut the exact same binary's cold release build down to **`2.90 GiB` peak RSS and `< 30 s`** — a **14.4x memory reduction** with zero behavioral change.
- **Budget `< 4 GiB` for a cold release build.** `2.90 GiB` is that one binary. The largest suite builds peak at about `3.75 GiB` (`bbrain`) and `3.68 GiB` (`btest`).
- **Monitor & enforce it.** Spot oversized/complex functions with `blood map --hotspots` (inside a Blood package; use `blood map --sig` strictly for signatures). In `btest`, torture check `#27` mechanically enforces `<= 500` lines for `fn`/`pub fn` in its own top-level files so regressions are caught immediately, never weeks later on a release runner.

---

## 3. Capability Boundaries & the `provide` Law

Blood's algebraic effect system (`needs { ... }` / `provide { ... }`) is a superpower for testing and security — if you keep `provide` at the edge:

1. **Never `provide { std.sys.Host }` or `PoolTasks` inside library functions.** Any exported function that performs I/O should declare the narrowest capability it needs (e.g. `needs { std.sys.Fs, std.sys.Clock }`) and let the caller wire it.
2. **Keep `provide { std.sys.Host }` strictly in `main.blood` and `test` blocks.** This makes pure logic trivially testable with `MemFs` / `TempDir` and guarantees libraries cannot silently reach out to the network or spawn subprocesses.
3. **Declare minimal `caps` and `grants` in `package.blood`.** For example, when pulling an external package like `tls.io`, grant only the exact capabilities needed (`Dep { name: "tls.io", source: .Blood, caps: [.Fs, .Net] }` and `Grant { via: ["tls.io", "tls"], caps: [.Fs] }`).

---

## 4. Systems & Cross-OS Engineering (`arm64` Darwin + `x86_64` Linux)

Shipping single-file native binaries across macOS Apple Silicon (`arm64`) and Linux (`x86_64`) surfaced four subtle OS traps worth encoding in every project:

### A. Follow Symlinks with `stat_follow_os`, Never `lstat` or Plain `std.sys.Fs.stat`
Multi-call binaries (`bloodtools`), Homebrew shims, and `~/.local/bin` installs rely heavily on symlinks. Checking file size, permissions, or executability with `lstat` — or plain `std.sys.Fs.stat`, which **ALSO behaves like `lstat` and does not follow symlinks** — inspects the symlink itself instead of the target binary. Always use the real compiling call:

```blood
std.sys.Fs.stat_follow_os(std.path.OsPath.from_str(bin_path))?
```

### B. `64 KB` Pipe Deadlock (`git cat-file --batch`)
Both macOS and Linux default pipes fill at **`64 KB`**. If a Blood parent process writes a large batch of object hashes to a child process's `stdin` (such as `git cat-file --batch`) before reading `stdout`, both processes block forever once `stdin` and `stdout` fill simultaneously.
- **Fix:** Send **`<= 32 KB`**, then drain `stdout` before writing the next batch.

### C. Target-Scoped FFI Link Blocks in `package.blood`
Blood `0.0.30` supports clean target-scoped `Link` blocks inside `Ffi`:

```blood
ffi: Ffi {
    symbols: ["my_shim_*"]
    common: Link {
        c_sources: ["src/ffi/shim.c"]
        libs: ["z", "sqlite3", "ssl", "crypto"]
    }
    linux: Link {
        libs: ["panelw", "ncursesw", "tinfo"]
    }
    macos: Link {
        c_flags: ["-I/opt/homebrew/include"]
        ld_flags: ["-L/opt/homebrew/lib", "-Wl,-rpath,/opt/homebrew/lib"]
        libs: ["panel", "ncurses"]
    }
}
```

Keep C shims tiny, isolate OS differences behind `#ifdef __APPLE__`, and verify both `macos` (`arm64`) and `linux` (`x86_64`) builds before tagging a release.

### D. Non-Login Remote Shells
When invoking Blood binaries over `ssh` or `bssh` on remote Linux/macOS hosts, non-login shells frequently omit `~/.local/bin` and `/opt/homebrew/bin` from `PATH`. Always normalize remote invocations with:

```sh
sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; bloodtools doctor'
```

---

## 5. Cross-Compiling & Distributing Binaries (`arm64` + `x86_64`)

Prebuilt distribution is what makes native Blood tools adoptable in `< 2 s` with zero compiler requirement:

- **Per-platform release binaries:** Build release binaries natively on macOS `arm64` and Linux `x86_64` (using `blood build --release -o <name>`), publish SHA-256 checksums, and let `install.sh` verify every download before placing it in `~/.local/bin`.
- **Single-file multi-call bundle (`BLDTLS02`):** For ephemeral cloud sandboxes (E2B, containers, air-gapped VPS hosts), `bloodtools pack` bundles all suite binaries and the library of `bpython` into one self-verifying executable. Symlinks dispatch each tool name, extracting on first use to `${XDG_CACHE_HOME:-$HOME/.cache}/bloodtools/<sha12>/<tool>` with SHA-256 verification.
- **Two assets, one content:** a bundle and an archive that are built side by side drift apart unnoticed. `bloodtools pack compare BUNDLE ARCHIVE` checks every name, SHA-256 and mode, and the list of required files. Make it part of the packaging script.
- **Files beside a binary:** a runtime that needs data files looks for them relative to its real path (`../share/<name>`), so `bin/` and `share/` move together. An updater replaces such a folder as a whole, because a merged one keeps files that the new version dropped.
- **Minimal runtime footprint & dynamic linking:** All **23 prebuilt CLIs** link only system libraries on macOS, `bpython` included. Across published benchmarks, tools run offline in **`2–34 MB`** RAM with microsecond startup.

---

## 6. Agent-First Tool Design Principles

When 10+ AI coding agents run concurrently against a large repository, traditional developer tools fail in predictable ways: multi-second Python/Node cold starts, 40k-token stdout dumps, focus-stealing browser windows, and orphaned child processes. Every tool in `bloodtools` follows five agent-first rules:

1. **Structured & compact outputs:** Always offer `--json` for programmatic callers and compact default/summary output (`--compact`) that preserves every failure line while stripping noise (e.g. `bcomp run -- <cmd>` compresses by default even in non-TTY agent shells with native domain compressors for `vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, and `blood`, `--session <id>` delta (`-98.7%`), and `pack --slices`; `btest --compact` shrinks failures by `89%–97%` and supports `--cache-shared` WAL, `--changed-from <ref>`, `--progress-jsonl`, and `cache merge`; `bview` offers self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diffs, and a slim `5.9 KB` MCP `tools/list`; `bbrain` runs `< 50 ms` git-watermark refreshes (`--full`), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, `REMOVED` detection, and `~/` expansion).
   Compression must also know when to stay away: `bcomp run` passes valid JSON, NDJSON, NUL-delimited streams, and `--json`/`--porcelain` output through verbatim (`--force-compress` overrides), caps RAM at 32 MiB per stream (`--max-capture-bytes N`) and works with a read-only `TMPDIR`.
2. **Predictable exit codes & exact per-tool kill switches:** `0` = success, `1` = runtime/check failure, `2` = CLI usage error (`bbrain` DB errors exit `2`; `bmerge apply` exits `1` when refused on a moved base or dirty/linked checkout and `2` on an invalid/non-landable receipt; `bssh --timeout` exits `124`; `bssh --policy <toml>` deny exits `77`). "Could not check" is never "all clear": `bdiff-live claim-check` exits `2` when `--repo` cannot be scanned. Kill switches vary by tool — do not assume suite-wide exit `78`:
   - `BVIEW_OFF=1`: exits `78` (`--version` and `doctor` still run)
   - `BSSH_OFF=1`: `exec`, `up`, `run`, `ping` exit `78`; `status` and `doctor` still run
   - `BTEST_OFF=1`: `run` falls back to `python3`, `pytest` to stock `pytest`, `selftests` to stock `bash`, with inherited output and the real exit code; `shard`, `canary` and a missing stock runner exit `78`, never silent `0`
   - `BSYNTH_OFF=1`: `pr-check`, `nightwatch`, MCP only (does NOT stop `scan`)
   - `BDIFF_OFF=1` or its alias `BDIFF_LIVE_OFF=1`: `claim-check` exits `0` (empty stdout in text mode, valid JSON with `"disabled":true` under `--json`), MCP only (does NOT stop `scan`)
   - `BMERGE_OFF=1`: `apply` and `rollback` change nothing, report `REFUSED_OFF` and exit `0` (does NOT stop `plan`/`bisect`)
   - `BROUTE_OFF=1`: `pick`, MCP only (does NOT stop `spin-check`/`quota`)
   - `BCOMP_OFF=1`: passes through wrapped command exit code; `BBRAIN_OFF=1`: MCP only; `bpython`: no kill switch.
3. **Zero leaked daemons or browsers:** Track spawned PIDs, tear down sessions deterministically, and expose `doctor --cleanup` / `down`.
4. **Portable `< 950 KB` HTML reports:** Agent chat UIs and sandbox viewers often cap HTML previews at `1 MB` and block relative local file paths. Inline screenshots as compressed WebP data URIs, keep total HTML under `950 KB`, and apply `flex-shrink: 0` on zoomed images so lightbox previews remain crisp at 300% zoom.
5. **Thin stdio MCP servers & single-spawn fleet checks:** Ten tools expose their native engine over newline-delimited JSON-RPC stdio (`bview mcp` with slim `5.9 KB` `tools/list`, `bbrain mcp --db PATH`, `bsynth mcp`, `bcomp mcp`, `bdiff-live mcp`, `bssh mcp`, `bcode mcp`, `bcloud mcp`, `bedit mcp`, and `broute mcp` exposing `broute_pick`, `broute_spin_check`, `broute_quota`) with sub-millisecond dispatch (`0.04–0.35 ms`). Use `bloodtools versions --json` for a `< 5 ms` warm single-spawn version & SHA-256 inventory of the entire installed fleet.
6. **Adversarial torture gates.** Run each tool’s current torture suite and verify that planted defects stay red. Run the hub’s shim and sync rehearsals with staged binaries.
7. **A stand-in must prove that it equals the original.** The shims of `bloodtools` replace `grep`, `rg` and `git` only where both print the same bytes. A matrix of over 28,000 calls and 5,000 random patterns found what reading the manuals did not: BSD `grep -o` does not always pick the longest match, and Apple's Git names the first branch by a setting of its own. When unsure, hand over to the original before anything is printed, and say why in the log.
8. **Clean up what costs money from outside.** `bloodtools upgrade-check --boat` starts its Linux sandboxes from a supervisor in a session of its own. The supervisor deletes them when its input ends, which also happens when the main process is killed. A command counts only with its exit status, so a cut connection is "no verdict" and never a pass. A new Boat sandbox moves its home folder from the network to its disk in the first minute. Wait for that before you build in it.

---

## 7. Real-World Numbers Across Public Repositories

These historical measurements come from Blood release builds on macOS arm64 and Linux x86_64.

The table preserves the tool versions used for each historical measurement. See the release inventory above for current versions.

| Workload / Benchmark | Public Target | Blood tool | Measured Result |
|---|---|---|---|
| Full-repo symbol & commit search | `torvalds/linux` (`1,001,463` items, `35M` LOC) | `bbrain` | **`3.19 ms`** query · **`12.16 MB`** RAM (offline) |
| Git history + semantic lookup | `microsoft/vscode` (`174,335` commits) | `bbrain` | **`5.91 ms`** query · **`1.12 ms`** incremental git refresh |
| Multi-language crash/race static scan | `microsoft/vscode` (`3.15M` LOC, `10,086` files) | `bsynth` | **`566–624 ms`** · **`26.8–33.2 MB`** RAM · **`2.41M`** chaos timelines/s |
| C/Python race & crash scan | `python/cpython` (`408k` LOC) | `bsynth` | **`202 ms`** · **`16.8 MB`** RAM |
| Full CPython 3.12 stdlib execution | `python/cpython` (`313` unmodified `Lib/test/` suites) | `bpython` | **`22,670`** passing cases (**`311/313`** 100% OK) · **`1.31x`** faster startup |
| Multi-worktree collision scan | `155` active worktrees (`272k` files) | `bdiff-live` | **`4.56 s`** full scan · **`0.12 ms`** cached `claim-check` (`~20 ms` live `--repo`) · **`12.0 MB`** RAM |
| Multi-provider agent log compression | `8.46 GB` (`238,739` tool calls) | `bcomp` | **`1.28 GB/s`** · **`56.9 µs`**/call · **`99.87M`** tokens saved |
| 50-VU live HTTP load + headless QA | Local web server + headless Chrome pool | `bview` | **`34,492 req/s`** (`1.03 ms` p50) · **`2.91 MB`** idle daemon RSS |
| Encrypted remote shell + PTY resume | Mac `arm64` <-> Linux `x86_64` | `bssh 1.6.1` | **`39 µs`** RTT · **`0.49 ms`** PTY resume · **`3.91 MB`** idle RAM · **`99.92%`** log cut · `37/37` torture |
| Pure-quality multi-account routing | Multi-provider fleet + T3 SQLite | `broute 1.6.1` | **`453 µs`** warm pick (**0% cost penalty**) · `quota --remote` + burn-rate ETA · `106/106` tests |
| Speculative batch merge + split/CAS | `8–16` parallel branches | `bmerge` | **`47 ms`** 8-branch fold · `--overlap-strategy split` + `verify-remote` CAS · **`315 ms`** apply · `9/9` torture |
| Native Git staging & commit (zero hooks) | 1,200-file repo, 1–5 files | `bgit 2.7.0` | **`2.9–4.4 ms`** `add` · **`3.7–5.5 ms`** `commit` (**`3.5x`** faster than C `git` on Mac) · 100% `git fsck --full --strict` |
| HTTP/SSE & MCP wiretap + loop breaker | Local loopback & stdio MCP | `bproxy 1.1.1` | **`7–19 µs`** HTTP overhead · **`1 µs`** MCP own time · `22/22` secrets scrubbed · `24/24` torture |
| Dual-OS kernel sandbox | macOS Seatbelt + Linux Landlock v4/seccomp | `bsandbox 1.1.1` | **`1.13 ms`** Linux startup · **`2.6 MiB`** RSS · `64/64` escape torture on both OSes |
| JSONL query, process start included | 10,000 lines (1.3 MB) | `bjq 1.2.0` | **`4.0 ms`** vs `17.2 ms` for `jq 1.8.2` · same output |
| Dependency folder clone | 5,000 files on APFS | `bsap 2.7.0` | **`32.8 ms`** with `--trust-cache` · `63.7 ms` with the secret scan · `773 ms` for `cp -R` |
| Tests that start Python | 400 `unittest` tests in 20 modules | `btest 1.7.0` | **`296 ms`** in your own CPython · `4.83 s` for `python3 -m unittest` |
| Cold `--release` compiler memory | Large multi-module Blood CLI | Blood compiler | **`41.7 GiB` -> `2.90 GiB`** (`< 30 s`) after `<= 450`-line split |

---

## 7b. Hard-Won `v0.6.0` Optimization & Agent-Contract Lessons (20 Repos on Blood `0.0.26`)

After upgrading all 20 repositories to Blood `0.0.26` and running six independent cross-provider audits against 101 live agent feedback items, six recurring lessons separated "fast prototype" from "zero-friction daily driver":

1. **Correctness and clear errors beat extra milliseconds:** A tool that silently exits `0` on an unknown flag, drops a second `--module`, or returns `count: 0` on a 10,000-char line wastes 100× more agent time than a 5 ms slower tool. Enforce exit `2` naming the bad flag + one working command across every CLI and subcommand.
2. **Never scan cold stores on warm reads:** `broute pick` jumped from `669 ms -> 5.28 ms` (`126x`, `0.45 ms` cached) once warm picks stopped re-opening a 48,000-run SQLite database when the cached matrix was already on disk.
3. **Skip work the active mode doesn't need:** Skipping SQLite init on clean uncached `btest` runs cut peak RSS `-28%` (`8.2 -> 5.9 MiB`); skipping printable policy formatting on Linux execution trimmed `bsandbox` startup; skipping hashing/redaction in quota-only mode kept `bproxy` at `7–19 µs`.
4. **Never lie with placeholders or hidden state:** Show `(from cache)` on cached test passes, print index age on search answers, account for every skipped item (`active + stale + clean = total`), drop guessed caps/ETAs when a live provider quota reading exists, and emit `null` / `"unknown"` (never `0.0`) when a quota probe is unavailable.
5. **Single-pass multiline parsers prevent false alarms:** Tracking multiline quotes and heredocs across lines in `blint`'s `UNQUOTED_GLOB` rule eliminated `28/31` real-repo false positives while cutting scan time `2.5x` (`26.0 -> 10.5 ms`).
6. **Blood `0.0.26` migration checklist:** Declare direct `Dep` edges (`#8925`, removing redundant `Grant` rows on direct deps), drop `.to_owned()` on scalar `Map.get_view()` values (`#9371`), use direct `for x in move vec` instead of `@inline std.Vec.drain_with` when early-returning with `?`, and set `BLOOD_CC` when building on Linux hosts without a global `clang`.

---

## 8. The Shipping Checklist

Before committing or cutting a release of any Blood tool:

```sh
blood check                           # zero type/effect errors
blood lint                            # 0 warnings/findings
bcomp run -- blood test               # compresses by default even in non-TTY shells (--raw/--verbatim for raw; --boundary tool-result still supported)
bsynth scan --repo . --json           # exits 1 on any hazard (including HIGH); triage findings cleanly (or use bsynth pr-check --fail-on critical)
./<tool> torture-check --all --json   # adversarial torture suite passing
blood build --release -o <tool>       # verify < 30 s & < 4 GiB cold RSS
bloodtools upgrade-check --boat --only <tool>   # the same checks on Linux, for a maintainer with Boat
```

And always verify public-repo hygiene: zero personal home directory paths, zero private IPs or hostnames, zero secrets, and untouched `logo/` and `LICENSE`.
