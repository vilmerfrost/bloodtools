<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

**Live Showcase & Real-Time Speed Races:** **[bloodtools.bloodpkgs.org](https://bloodtools.bloodpkgs.org/)** *(generated in pure Blood `0.0.26`)* · **Docs & Tool Directory:** **[bloodtools.bloodpkgs.org/docs/](https://bloodtools.bloodpkgs.org/docs/)** · **When to Build in Blood:** [BLOOD_FIRST.md](BLOOD_FIRST.md) · **Field Guide:** [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) · **Agent Skill:** [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md)

**bloodtools v0.6.0** bundles **17 Blood CLIs** with the hub for **18 executables** on macOS arm64 and Linux x86_64. The current source tree uses three shared libraries across 21 repositories, including `bsafe`, `bcow` and `btelemetry`. The optional `bpython` runtime is a separate install.

### New in `v0.6.0`

Use `bloodtools guide` in any directory for 18 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.

`bproxy 1.0.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.0.0` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

Use `bloodtools mcp-config bproxy` or `bloodtools mcp-config bsandbox` to wrap `bcode mcp`. The default `all` includes the nine standalone servers only. Hub commands accept `--help`. Unknown and repeated flags exit 2 and name the flag. Use `--hosts a,b` for several sync destinations.

`btest 1.5.0` changes the cache key. `--compact` prints only the summary and `rerun:` preserves the original flags.

Blood `0.0.26` powers all 18 CLIs and all three shared libraries on macOS arm64 and Linux x86_64. The suite passed `395/395` torture checks and `btest` caught `50/50` mutations.

**bguard v3.1.0** passed `68/68` tests and `44/44` torture checks. The **Zero-Friction Hard-Denylist** allows valid calls by default across all seven providers. You can use `# comments`, globs, `if`, `for`, `while`, inline environment variables and `$(...)` with Git, `gh`, `npm`, `pnpm` and POSIX tools. For example, `NODE_ENV=test npm run custom` and `gh pr merge 42 --squash` pass without a rule.

**Before upgrading from v2**, review host permissions. Scripts, network requests and repository changes now pass by default. Keep user approval for merges in the host or route them to a trusted approval hook.

Only Group A triggers a built-in command denial.

- **Secrets** — `bsafe.fence` checks paths and resolved targets for secrets such as `.env` and private keys.
- **Git** — forced or deleting pushes, including `--force-with-lease`, `--mirror`, `--prune` and refspecs starting with `+` or `:`.
- **GitHub** — `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key` and `gh gpg-key`.
- **Catastrophic destruction** — commands such as `dd`, `mkfs`, `shred`, removal of root or home, and dangerous permission changes.

Explicit policy denials and deferrals still block calls. Malformed events and invalid policies fail closed. Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks.

Keep both policy directories outside the agent’s writable tree. For example, run `bguard dispatch --provider claude --policy-dir /etc/bguard/global.d --policy-dir /etc/bguard/project.d`. Put this rule in a project TOML file.

```toml
[[rules]]
id = "approve-key"
action = "allow"
match_tool = "Bash"
match_exec = "scripts/approve.sh"
allow_secret_globs = ["keys/app.key"]
```

This permits `./scripts/approve.sh keys/app.key`. A global denial still wins. The same key stays blocked for `cat`, redirects and file reads.

The guard inspects nested shell commands, paths and arguments without running them. It cannot inspect script contents or predict runtime values. Keep independent host controls in place.

### Hook dispatch

Use `bguard dispatch --provider claude` for PreToolUse events. The firewall runs first. An allowed call returns `{}` unless a TOML `[[escalate]]` rule matches. Only the first match starts the trusted fallback. The [cold fast path](https://github.com/vilmerfrost/bguard/tree/80b6ad8d12b4ed6da58c07e167297d2a7550b69c) took a median of **1.591 ms on Mac** and **0.786 ms on Linux** across 50 runs per platform.

```sh
bguard dispatch --provider claude --policy-dir DIR --escalate-cmd PATH --escalate-arg ARG
```

Use `--policy FILE` for a single policy. Match tools, paths, commands, substrings, files, directories or environment variables. Check a routing decision with `bguard explain --tool` or add `expect = "escalate"` to a `bguard test-policy` case. Neither command starts the fallback.

The hub passes stdin directly to the tool. A piped event reaches the same command through `bloodtools bguard dispatch` and the single-file bundle's `bguard` link. Packaging checks that a piped `git status` event returns `{}`.

### Other suite features

- `bssh` puts **Paste** on the first mobile keybar. It uses the Clipboard API over HTTPS and a paste prompt over HTTP. On macOS, `bssh service install --os macos --background` sets the launchd session type to `Background` so remote users can answer sudo prompts in the terminal.
- `bcomp` redacts tokens on non-verbatim stdout, even when output is too short to compress.
- `git diff | blint review --diff -` reads a patch from stdin.
- `btest --version` and `-V` print the installed version (`btest 1.5.0` in the `v0.6.0` bundle). Subcommand `--help` and `-h` exit 0 in `btest`, `blint` and `bguard`.

- `bloodtools sync --pin FILE` verifies the SHA-256 pin, bootstraps missing hubs and upgrades `bssh` in place. Use `--check --json` to preview a rollout. Run `bloodtools update` for a local upgrade.
- `bguard 3.1.0` runs `bguard hook --provider claude --policy-dir DIR` directly. Match tools and paths, check files and environment variables without spawning a process, and read `deny_code` on a denial.
- `broute 1.5.0` collects usage with `broute quota --live` or `broute watch --live`. Picks read a schema 1 snapshot with reset times and shared account pools. The warm benchmark took 453 µs and returned 682 B of JSON, 86% smaller.
- `btest` detects `.venv` or uses `--python PATH`. In `auto`, stock pytest confirms failing files when available. The simulator supports pgvector, roles, settings and row-level security (RLS). Native `psycopg` can also connect over TCP.

Try `bguard hook --help`, `blint review --help` or `btest pytest --help` for command-specific usage.

### Suite coverage · 395/395 torture checks

These eight CLIs cover 221 torture checks. The links point to the source revisions used for this release. The eight speed races retain their original benchmark data and check counts. `bguard` reports `3.1.0`, `bproxy` and `bsandbox` report `1.0.0`, and the other five report `2.5.0`.

| CLI | What it does | Benchmark | Tests · torture |
|---|---|---|---|
| [`bgit`](https://github.com/vilmerfrost/bgit/tree/cd9dc07612e6d5f59627cc8e6cb3e5b407ce5f43) | Read history, stage files with add, commit and merge trees natively. Missing targets exit 2. Use the same engine as a library, CLI or .bext extension. | 0.07 ms log · 0.19 ms merge-tree | 67/67 · 24/24 |
| [`bcode`](https://github.com/vilmerfrost/bcode/tree/fe6412de6630a26698d58179c1453c3f188725ee) | Read, search, glob, outline and pack source files. The MCP server exposes code_pack and checks arguments strictly. | 1.88 ms read · 1,938 B tools/list | 32/32 · 20/20 |
| [`bsap`](https://github.com/vilmerfrost/bsap/tree/65b2d3f83260fede4118ee4ae66f1b0cb9376288) | Claim warm Git worktrees with APFS or Linux FICLONE copy-on-write clones. MIT fork of rtzll/sap. | 5.5 ms warm claim · 99.5% disk saved | 16/16 · 15/15 |
| [`blint`](https://github.com/vilmerfrost/blint/tree/9f27ab777c4e6664e046d2c4f0d8e03fc76d5ae4) | Review changes before a PR. Lock policy to the base ref, lint multiple languages and export SARIF 2.1.0. | 3–8 ms review | 24/24 · 19/19 |
| [`bguard`](https://github.com/vilmerfrost/bguard/tree/80b6ad8d12b4ed6da58c07e167297d2a7550b69c) | Check PreToolUse events across seven providers. Allow everyday commands by default and block Group A plus explicit policy denies. | Cold dispatch · 1.591 ms Mac · 0.786 ms Linux | 68/68 · 44/44 |
| [`bcloud`](https://github.com/vilmerfrost/bcloud/tree/41b34b5f500397d867d8e6c7b3684186546d2b17) | Inspect PostgreSQL, Docker, Bicep and .env files from the CLI or MCP. PostgreSQL uses SCRAM and traces view columns to base tables for redaction. | 520 probes · 0 bytes leaked | 66/66 · 11/11 |
| [`bproxy`](https://github.com/vilmerfrost/bproxy/tree/a9687232956fcf87531953cc22744e1fdb192165) | Record and replay agent calls, break loops and export quota. | HTTP/SSE and MCP stdio | 24/24 · 24/24 |
| [`bsandbox`](https://github.com/vilmerfrost/bsandbox/tree/940399c01a0b48391a6c273e43f310bbed5bc242) | Apply kernel filesystem and network policies. | Seatbelt or Landlock and seccomp | 23/23 · 64/64 |

### Shared Libraries

These `v0.1.0` Blood packages are source dependencies. They add no commands and require no Python.

- [`bsafe`](https://github.com/vilmerfrost/bsafe/tree/bd21c96) provides a `.Fs`-only secret fence, a TOCTOU-pinned reader and a redactor. It passed 31/31 tests.
- [`bcow`](https://github.com/vilmerfrost/bcow/tree/aa6dc93) uses a 38-line C11 shim for APFS `clonefile` and Linux `FICLONE`. It passed 9/9 tests on macOS APFS and 8/8 on Linux ARM64.
- [`btelemetry`](https://github.com/vilmerfrost/btelemetry/tree/eadbecc12be38da4d1345de07addf2e2ac8194b0) records local CLI usage. Source builds need a C11 compiler for its peak RSS shim. The pinned dependency uses `.Clock`, `.Env`, `.Fs` and FFI.

### Local usage statistics

```sh
bloodtools stats                         # last seven days, grouped by tool
bloodtools stats --days 0 --by-project   # all available history, plus project groups
bloodtools stats --tool bcode --project demo --json
bloodtools stats --file ./calls.jsonl --reset
```

The hub records a call after it finishes, including a stats query. Each local JSONL record holds the timestamp, tool, known command, project basename, elapsed time, peak RSS, stdout byte count, token estimate and exit code. The writer omits arguments, full paths and output content. Counts cover each process's own stdout writes. A dispatched child inherits stdout and accounts for its own writes if instrumented.

Project basenames can identify sensitive work. Set `BLOODTOOLS_TELEMETRY=0` or `BLOODTOOLS_NO_TELEMETRY=1` to disable recording. Set `BLOODTOOLS_TELEMETRY_FILE` to a dedicated file in a trusted directory. Otherwise the log is `$XDG_CACHE_HOME/bloodtools/telemetry.jsonl` or `~/.cache/bloodtools/telemetry.jsonl`. The writer rotates at 10 MiB and retains one backup.

When a shim passed calls on, `stats` ends with one line that compares Blood calls with fallbacks to the real tool:

```text
Shims: git 12 Blood / 3 fallback (80%) · pytest 8 Blood / 1 fallback (89%) · rg 5 Blood / 2 fallback (71%) · jq 3 Blood / 1 fallback (75%)
```

JSON then also holds `shims`, with `name`, `blood_tool`, `blood_calls`, `fallback_calls` and `hit_rate_pct` for each tool. Without fallbacks in the log both outputs stay as they were. The Blood numbers count every logged `bgit`, `btest`, `bcode` and `bjq` call, so direct calls are in them too. When Blood ran inside a shim call and the shim then passed that call on, it counts only as a fallback. `stats` finds these pairs by project, command and time, so a direct call in the same second can rarely be taken for one. The line follows `--days` and `--project`, and `--tool` leaves it out unless the tool is `bshim`.

`--file PATH` selects a log for reading or reset. Filters intersect. JSON always includes `by_tool` and `by_project`. Each group shows calls, nonzero exits, p50 and p95 wall time in ms, median and maximum peak RSS in MiB, total stdout bytes and estimated tokens. Each call contributes one estimated token per four bytes, rounded up. Projects with the same basename share a group.

**`--reset` removes the entire selected file and its `.1` backup.** It rejects filters. When resetting the active log, the reset call starts the new log. Use `BLOODTOOLS_TELEMETRY=0 bloodtools stats --reset` to leave it empty.

### Drop-in shims for `git`, `pytest`, `rg` and `jq`

On `main`, not in the `v0.6.0` release. The shims let a plain `git`, `pytest`, `rg` or `jq` call use a Blood tool when the answer is the same, so nobody has to remember new command names.

```sh
bloodtools shims enable                       # links the names in ~/.local/share/bloodtools/shims, prints the PATH line
export PATH="$HOME/.local/share/bloodtools/shims:$PATH"
bloodtools shims status                       # which binary each name reaches (add --json)
bloodtools shims disable                      # removes only links to bloodtools
```

Each shim is a symlink to `bloodtools`. There are no wrapper scripts and `enable` edits no shell file. Every call that Blood cannot answer exactly becomes the real binary through `execve`, so streams, signals and the exit status are its own.

| You type | Goes to Blood | Goes to the real tool |
|---|---|---|
| `git` | `init`, `rev-parse` and noninteractive `add` with `bgit 2.5.2`, plus `status`, `status --short` / `--porcelain` with `-b`, `-u*` or `--no-renames`, and `diff --name-only [--cached] [REV [REV]]` | Configuration overrides, interactive staging, unsupported flags, `log`, `show`, patches and other commands |
| `pytest` | `btest pytest` with supported flags, including `-k 'login and not slow'`, `-x` and `--exitfirst` in 1.5.2. A selection with no matches exits 5 | `--tb`, `--cov`, parametrized node IDs, settings that select tests or change verdicts (`addopts`, `testpaths`, `filterwarnings` and similar), and exits 2 or 78 from `btest` |
| `rg` | A literal pattern in one named file, with `-i -F -l -n -A -B -C` | Regular expressions, directories, stdin, no match, and all other flags |
| `jq` | `bjq` for common JSON and JSONL filters, files and pipes with `-r -c -s -n -e -S`, their long forms, `--tab`, `--arg`, `--argjson` and `-f FILE` | Terminal output, color flags, raw input, streaming mode, modules, YAML or TOML filenames, unsupported options, a missing bjq or a rejected query |

Install [bjq 1.0.0](https://github.com/vilmerfrost/bjq) separately beside the hub or on PATH. Keep real jq on PATH too. Use `bloodtools versions --json` to check for `btest` 1.5.2 and `bloodtools shims status` to locate `bjq`. Use `--tools git,pytest,rg` to enable only the original three in a new directory.

The shim saves piped JSON in a private temporary directory and waits for the query to finish before printing results. This lets jq reread the input after a failed attempt. Use `BLOODTOOLS_SHIM_JQ=0` for a continuous feed. The shim also holds btest output until it knows whether to retry with pytest.

The three new Git routes accept a leading `-C DIR`. Use [bgit 2.5.2](https://github.com/vilmerfrost/bgit/tree/090c138441d6fc452c3d79cf1eb1896d80f45ac7) beside the hub or on PATH. The shim holds both streams until bgit answers. An unsupported request (exit 2 or 4 with empty stdout) goes to Git with its original arguments and one `git-fallback` row. A global `-c`, `GIT_DIR`, `GIT_WORK_TREE` or `GIT_INDEX_FILE` goes straight to Git.

- `git init` takes `-b` / `--initial-branch`, `--bare`, `-q` / `--quiet` and a directory. Git handles templates, shared repositories, separate Git directories, object formats and conversion of a checkout's Git directory to bare (bgit exit 3). A fresh, non-quiet init stays with Git when it might print default branch advice. Use `-q`, `-b` or a global `init.defaultBranch` to use bgit for new repositories. bgit creates no sample hooks.
- `git rev-parse` resolves revisions and reports repository paths, including in linked worktrees. Git handles ranges, `HEAD:file`, `@{u}` and `--`. Exit 128 and a quiet verification failure (1) are final answers.
- `git add` supports files, folders, `--`, `-A`, `-u` and `-f`. An explicit fence refusal (exit 3) is final, even with `-f`. For broad selections bgit lists withheld files. Git handles interactive options, alternate indexes and unsupported filters.

Only the `status` and `diff --name-only` translations require the top of a checkout. Git keeps those calls for terminal output, possible renames, conflicts, submodules, detached heads, a branch behind its upstream, other languages and settings that change the output. `rg` keeps a file whose folder also holds folders or links, because `bcode` would walk them.

- **Off switches:** `BLOODTOOLS_SHIMS_OFF=1` for all shims, or `BGIT_OFF=1`, `BTEST_OFF=1`, `BCODE_OFF=1` and `BJQ_OFF=1` for one. `BLOODTOOLS_SHIM_GIT=0` bypasses bgit and `BLOODTOOLS_SHIM_JQ=0` bypasses bjq.
- **`BLOODTOOLS_SHIM_RG_DIRS=1`** also sends directory searches to `bcode`. **It skips files that `rg` shows:** binary files, files over 2 MiB, hard links and names that look like secrets. It also ignores `.ignore` files. That is why it is off by default.
- **`BLOODTOOLS_SHIM_GIT_COMMIT=1`** sends `git commit -m` to `bgit`, which runs **no Git hooks**. Off by default.
- **No loops:** the search for the real binary skips every shim directory and every path that leads back to `bloodtools`. `BLOODTOOLS_SHIM_DEPTH` counts nested calls: from 2 a shim runs the real tool, `/usr/bin` first, and at 8 it stops with exit 126.
- **Cost:** a passthrough adds one process start, about 1.2 ms on Apple Silicon. `git status` through `bgit` took 4.4 ms, against 5.2 ms for Git.
- **Downgrades:** run `bloodtools shims disable` before you install `v0.6.0` or older. Those hubs do not know the names `git`, `pytest`, `rg` and `jq`.
- **Telemetry:** a call that goes to the real tool adds one `bshim` row to the [local log](#local-usage-statistics), with the command `git-fallback`, `pytest-fallback`, `rg-fallback` or `jq-fallback` and no arguments or paths. `execve` leaves nothing to measure afterwards, so the row holds the time of the shim and exit 0, not those of the real tool. Only a call with bytes that are not UTF-8 is waited for and holds the real exit status. A call that Blood answers is recorded by the Blood tool alone. Tools from `v0.6.0` and older record nothing, so their hits are missing from `stats`. `BLOODTOOLS_TELEMETRY=0` turns all of it off.

With git, rg, jq, bgit, bcode, btest 1.5.2 and bjq on PATH, run `sh cli/shims_e2e.sh` after a build to compare the shims with the real tools in a temporary directory.

### Hub and existing commands

- **`btest` (`34/34` torture + `50/50` mutate):** `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>` affected-test selection, `--progress-jsonl` live streaming, and `cache merge` across shards.
- **`bmerge` (`9/9` torture):** `--overlap-strategy split` with transitive `--depends`, `--branch-meta` commit trailers, `verify-remote` CAS pre-flight, and `rollback --sync-worktree` with linked worktree check.
- **`bcomp` (`17/17` torture):** Native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`), `--session <id>` delta (`-98.7%`), `pack --slices`, and NDJSON/NUL bypass.
- **`bdiff-live` (`11/11` torture):** `export-active --json`, `--merge-remote` multi-host conflict detection, `MIGRATION_COLLISION`, and extended `MANIFEST_CONTENTION`.
- **`bbrain` (`20/20` torture):** `< 50 ms` git-watermark refresh (`--full` to force rebuild), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, and `REMOVED` detection.
- **`broute 1.5.0` (`73/73` unit tests):** `453 µs` pure-quality skill routing (0% cost penalty), multi-account failover, T3 SQLite + outcomes snapshot, per-account pooling, `claude-fable-*` exclusion, `quota --remote`, and burn-rate ETA.
- **`bsynth` (`14/14` torture):** Whole-file default `pr-check`, opt-in `--changed-lines-only`, and audited non-CRITICAL `# bsynth-ok: <reason>` suppressions.
- **`bssh 1.5.0` (`32/32` torture):** `0.49 ms` PTY resume, `known_hosts` TOFU, `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all`, non-TTY `stdin` EOF, `--policy <toml>` (`exit 77`), outbound phone relay / Face ID Passkey, and zero-bloat Red & Black Web/PWA UI.
- **`bview` (`37/37` torture):** Self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diff, and slim `5.9 KB` MCP `tools/list`.
- **`bloodtools` CLI (`v0.6.0`)** inventories all 18 CLIs plus optional `bpython` in one process. Warm runs target `< 5 ms`.

Run `bloodtools versions --json` for one inventory of the running hub, 17 companion tools and optional `bpython` (omit `--json` for text). Warm runs reuse hashes and versions from `$XDG_CACHE_HOME/bloodtools/versions-cache.json` (default `~/.cache/bloodtools/versions-cache.json`) validated by resolved path, file identity, size and nanosecond timestamps. Pass `--no-cache` to rehash every binary.

In single-file mode the inventory hashes each embedded tool separately. `bguard` now reports its own version. The hub recognizes `blint` and older `bguard` builds by their help text and marks those rows with `version_source: "catalog"`. Check SHA-256 to distinguish custom builds.

Nine tools expose stdio MCP servers (`bview`, `bbrain`, `bsynth`, `bcomp`, `bdiff-live`, `bssh`, `broute`, `bcode`, `bcloud`). The existing commands retain their per-tool kill switches (`BVIEW_OFF=1` exits `78` except `--version`/`doctor`; `BSSH_OFF=1` exits `78` on `exec`/`up`/`run`/`ping` while `status`/`doctor` still run; `BTEST_OFF=1` falls back to stock `python3`/`pytest`/`bash` for `run`/`pytest`/`selftests` (`shard`, `canary` or a missing runner exit `78`, never silent `0`); `BSYNTH_OFF=1` disables `pr-check`/`nightwatch`/MCP only, not `scan`; `BDIFF_OFF=1` or `BDIFF_LIVE_OFF=1` disables `claim-check` (exit `0`, valid JSON under `--json`) & MCP only, not `scan`; `BMERGE_OFF=1` makes `apply`/`rollback` report `REFUSED_OFF` and exit `0`, not `plan`/`bisect`; `BROUTE_OFF=1` disables `pick`/MCP only, not `spin-check`/`quota`; `BCOMP_OFF=1` passes through the wrapped exit code; `BBRAIN_OFF=1` disables MCP only; `bpython` has no kill switch).

## Existing command benchmarks

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3`, `pytest`, `sandbox-exec`, Bash `selftests`, `linux-canary` & cold E2B shards | **Stages 1–7B:** **`22,494`** real outcomes verified across `1,271` modules (**`0`** false greens) · **`240x`–`581x`** native macOS Seatbelt pool · **`141.6x`** warm AST cache · **Stage 2–5 `bpy`** pure-Blood Python VM (`libpython_loaded=false`, `9 MB` RSS) · **Stage 3 `bpy-aot`** **`13.4x–36.7x`** native speedup, **`--chaos`** (`time.sleep(5)` in **`0.17 ms`**), & **`btest watch`** · **Stage 4–6** E2B portable warm cache (`2.9 KB` -> `0 ms` hit), **`315.4x`** `selftests` discovery (`7.5 ms`), pure-Blood Postgres Wire v3 Turbo `SAVEPOINT`/rollback + `--jobs 8` (**`12.4x–31.7x`** faster cold PG17, **`1,176x–1,957x`** warm) · **Stage 7B** persistent `bpython` worker pool + `bpy_pg` bridge (`238/270` real Docker PG17 modules, `0` `python3` spawns), `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>`, `--progress-jsonl`, `cache merge`, `--compact` (`-89%` to `-97%`), `--flake-check`, & `--strict-blood` · `50/50` mutations · **`34/34` torture PASS** |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell/MCP dumps, full-file reads & Turn-0 wallpaper | **`1.28 GB/s`** 5-provider auditor (Antigravity, Claude, Codex, Muse, Droid) · **`99.87M`** raw / **`4.35B`** context tokens saved over 14d at **`56.9 µs`** (`0` cache busts) · native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`) · `--session <id>` delta (**`-98.7%`**) · **`-96.3%`** `pack --slices` task capsules (`10.8 ms`) · **`-77.0%`** `turn0-export` · JSON / NDJSON / NUL bypass (`--force-compress` overrides) · 32 MiB RAM cap per stream · **`17/17` torture PASS** |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | Searches the **Linux kernel (`1,001,463` items, `35M` LOC, `11.49M` postings) in `3.19 ms` (`12.16 MB` RAM)** & **VS Code (`174,335` commits) in `5.91 ms`** · **`< 50 ms`** git-watermark refresh (`--full`) · capped top-level `"warnings"` (+ `warnings_omitted`) · `--workspace-config` · `REMOVED` & `Done != Live` detection · `0.95 ms` under 600-process WAL storm (`0` lock errors) · `0.35 ms` MCP · `index --jsonl` · **`20/20` torture PASS** |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock/TOCTOU races | **`1.05M–2.41M` chaos timelines/sec** (`2–4 MB` RAM) · scans **VS Code (`3.15M` LOC) in `566 ms` (`33.2 MB` RAM)**, **CPython (`408k` LOC) in `202 ms` (`16.8 MB`)**, & **Linux (`72k` files) in `487 ms` (`12 MB`)** across **8 ecosystems** · whole-file default `pr-check` + opt-in `--changed-lines-only` + audited non-CRITICAL `# bsynth-ok: <reason>` · **`0.04 ms` (`40 µs`)** MCP `check_file` · `--sarif` 2.1.0 · E2E `nightwatch` · **`14/14` torture PASS** |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`0.12 ms`** (`119 µs`) cached `claim-check` (`~20 ms` live `--repo`) · `export-active --json` + `--merge-remote` multi-host sync · `MIGRATION_COLLISION` & extended `MANIFEST_CONTENTION` · scans **`155` active worktrees (`272k` files, `7.6M` auto-merges) in `4.56 s`** (`0` hangs) · survived **`24,567` concurrent live reads** (`57–96 µs`) · `29 µs` MCP · **`11/11` torture PASS** · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · `--overlap-strategy split` (transitive `--depends`) · `--branch-meta` trailers · `verify-remote` CAS · **`2.41x`** parallel bisect (`--jobs 4`) · atomic **`315 ms`** CAS `apply` & **`40 ms`** `rollback --sync-worktree` (+ linked worktree check) · **`9/9` torture PASS** |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing, 429 walls & spinning agents | **`broute 1.5.0`:** **`453 µs`** pure-quality skill routing (**0% cost penalty**) · multi-account failover + per-account pooling · T3 SQLite + outcomes snapshot · `claude-fable-*` exclusion · `quota --remote` + burn-rate ETA · **`644 MB/s`** fleet miner (`13.1 MB` RAM) · incremental `pread` spin watcher & MCP · **`73/73` unit tests PASS** |
| **`bssh`** | [vilmerfrost/bssh](https://github.com/vilmerfrost/bssh) | Cold `ssh`, slow `rsync`, fragile tunnels & heavy brokers | **`bssh 1.5.0`:** **`39 µs`** Ed25519 + ChaCha20-Poly1305 tunnel (`3.91 MB` idle RAM) · **`0.49 ms`** PTY resume · `known_hosts` TOFU · `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all` · non-TTY `stdin` EOF · `--policy <toml>` (`exit 77`) · outbound phone relay / Face ID Passkey · zero-bloat Red & Black Web/PWA UI · **`99.92%`** remote log compression · hard `--timeout` (`exit 124`) · **`32/32` torture PASS** |
| **`bview`** | [vilmerfrost/bview](https://github.com/vilmerfrost/bview) | Heavy Playwright/Node runtimes, 40k-token DOM dumps & focus-stealing browser windows | **`4.5 MB`** binary · **`2.91 MB`** idle daemon RSS · invisible 10-agent Chrome pool · self-healing `suggested_refs` + `auth_redirected` · zero-image clean `--baseline --diff-only` + **`<= 60 KB`** cropped WebP diff · slim **`5.9 KB`** MCP `tools/list` · **`-98.8%`–`-99.5%`** compact map/check receipts · **`34,492 req/s`** safe 50-VU load tester · blind 1Password login + `2 ms` `auth-clone` · **`37/37` torture PASS** |

> **Optional runtime — [`bpython`](https://github.com/vilmerfrost/bpython)** *(fork of `jgarzik/bpython`, MIT)*: Free-threaded pure-Blood Python 3.12 runtime (`22,670` passing CPython `Lib/test/` cases, `311/313` suites 100% OK) + persistent `--btest-worker`. Use `--with-bpython` to include it.

## Live Benchmarks

The [live speed race](https://bloodtools.bloodpkgs.org/#speed) compares eight workloads. Three comparisons cover a warm `bsap` worktree claim (5.5 ms vs 550 ms), an in-process `bgit` merge (0.19 ms vs 4.2 ms), and a streaming `bguard` check (28 µs vs 15.93 ms). The bars use elapsed time with a minimum of 1 ms. The `bcomp` example shows one call and the estimated time to process all 8.46 GB at 1.28 GB/s.

Historical benchmarks on Apple Silicon macOS `arm64` and Linux `x86_64` used Blood release binaries against real multi-million-line repositories (`torvalds/linux`, `microsoft/vscode`, `python/cpython`, `celery/celery`, and a 1,271-module production Python monorepo) and `8.46 GB` of local multi-provider agent transcripts.

<!-- picture -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/numbers-dark.svg">
  <img src="docs/numbers-light.svg" alt="bloodtools live benchmark summary across btest, bcomp, bbrain, bdiff-live, bsynth, bmerge, broute, and bssh" width="780">
</picture>
<!-- end picture -->

## How the commands fit together

```text
  Before coding  ──▶ bbrain (3.19 ms on 1M symbols offline: built, reverted, flag-OFF, or gap?)
               ──▶ broute (453 µs warm pick, live quota and spin watch)
                 ──▶ bgit, bcode (inspect code and history) + bsap (claim a worktree)
  While coding   ──▶ bcomp  (10.8 ms -96% task capsule + 57 µs 5-provider filter + JIT Turn-0 rules)
                 ──▶ bdiff-live (0.12 ms cached / ~20 ms live claim-check + 0.19 ms cross-lane watch, 12 MB RAM)
  Testing & proof──▶ btest  (Stages 1–7B: zero-spawn/240x Seatbelt -> bpy -> AOT/--chaos -> E2B/PG -> bpython pool + fn_hash/--compact/--flake-check)
                 ──▶ bsynth (1M/sec chaos prover + 566 ms VS Code scanner + 40 µs MCP + nightwatch self-healing)
                 ──▶ bview  (invisible 10-agent headless Chrome pool + -99.3% QA receipts + 34,492 req/s safe load + 3 ms PNG diff + ZK 1Password login)
  Review         ──▶ blint (PR policy and SARIF) + bguard (PreToolUse firewall)
                 ──▶ bcloud (redacted infrastructure inspection)
  Remote & fleet ──▶ bssh   (39 µs encrypted tunnel + 99.9% remote filter + Federated Hub + auto_pick broker + mobile PWA)
  Landing        ──▶ bmerge (batch fold + parallel O(log N) poison/pairwise bisect + atomic CAS apply/rollback)
```

## 1-Line Install (macOS `arm64` & Linux `x86_64`)

The installer verifies SHA-256 and installs all 18 CLIs in `~/.local/bin`. Prebuilt installations need no compiler or `sudo`.

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh
```

### Single-File Drop-In (E2B Sandboxes, Containers & VPS)

Downloads the single self-contained `BLDTLS01` multi-call executable (`bloodtools`) and symlinks the 17 companion commands to it (extracts each tool once on first use into `${XDG_CACHE_HOME:-$HOME/.cache}/bloodtools/<sha12>/<tool>` with SHA-256 verification):

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --single-file
```

### Options & Building From Source

```sh
# Install specific tools or a custom prefix
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --prefix /usr/local/bin --tool btest --tool bview

# Build from source (automatic fallback on unsupported architectures; requires Blood 0.0.26+ & git)
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --from-source
```

### Pin a release or include Python

`--sha256 HEX` overrides `BLOODTOOLS_SHA256`. Supply exactly 64 hexadecimal digits from a trusted source for the selected version, platform and asset. The tar archive and single-file bundle have different digests. The installer compares the pin directly before extraction or installation. Without a pin it verifies against the release's `SHA256SUMS`. Pinned installs reject `--from-source` and disable source fallback.

```sh
# Use the trusted digest for this platform and archive
sh install.sh --version v0.6.0 --sha256 "$ARCHIVE_SHA256"

# Build the optional runtime alongside the selected tools
sh install.sh --from-source --with-bpython --prefix "$HOME/.local/bin"
```

`--prefix` names the binary directory. `--with-bpython` installs the optional runtime there, with its standard library in `stdlib/` beside it. If the release has no complete runtime, an unpinned install with Blood and Git builds it from [bpython](https://github.com/vilmerfrost/bpython). Otherwise the installer reports the omission and prints source instructions. It only reports success after `bpython` runs `import json`, and it never replaces a `stdlib/` directory that isn't Python's. `bpython` always stays a separate binary, because a single-file bundle can't carry `stdlib/`. On macOS, install the headers with `brew install openssl xz`.

Run `sh install.sh --uninstall --prefix DIR` to remove the unchanged binaries and links listed in `DIR/.bloodtools-install`. This leaves modified files, optional `bpython`, its standard library and caches in place. Run `sh tests/install.sh` for offline checks.

For a pinned prebuilt install, add `--base-url URL` to use an HTTPS release mirror or a `file:///absolute/path` fixture. Put the asset under `download/vX.Y.Z/` at that root. The installer requires `--sha256` or `BLOODTOOLS_SHA256` with this option.

### Update all 18 commands

For the first upgrade from any 0.5.x or older hub, rerun the installer. Those hubs validate a smaller roster and cannot accept the new bundle.

```sh
bloodtools update --check --json
bloodtools update
bloodtools update --version vX.Y.Z --sha256 "$ASSET_SHA256" --dir "$HOME/.local/bin"
```

On macOS arm64 and Linux x86_64, `--check` reports the current and target versions, platform, mode, directory and asset without writing files. By default the hub follows the latest GitHub release redirect. Use `--version vX.Y.Z` to select a tag. An equal version skips installation unless you pass `--force` or `--sha256`.

The default directory contains the resolved hub executable, with `$HOME/.local/bin` as a fallback. Use `--dir DIR` to override it. Links to the hub select single-file mode. Use `--single-file` or `--tarball` to change layout. The updater leaves `bpython`, `stdlib/` and the installer's uninstall record alone.

System curl handles HTTPS. Blood verifies the exact asset against `SHA256SUMS` and any additional 64-digit hex pin, then checks the 17 embedded tools or all 18 tar members before installation. Use an independently trusted pin to protect against a compromised mirror. Each file or link swaps atomically. A failed swap rolls back earlier changes. A power loss can interrupt the sequence. Check for an active update before inspecting a leftover private `.bloodtools-update` directory.

`--base-url URL` names a trusted HTTPS releases root. For offline tests, use `file:///absolute/path` with a `latest` text file containing the tag and `download/vX.Y.Z/` containing the asset and `SHA256SUMS`. Invalid arguments exit 2. Download, verification and installation failures exit 1.

### Sync a pinned release across hosts

The `v0.6.0` hub includes `bloodtools sync`. Run `bloodtools sync --help` for options. It needs no Python. Run it from a separate controller if the pinned release predates this command. Pass `--dir DIR` to target the installed suite.

```sh
bloodtools sync --pin bloodtools-pin.json --check --json
bloodtools sync --pin bloodtools-pin.json --hosts build-a,build-b
bloodtools sync --pin bloodtools-pin.json --all --remote-only
```

Replace each placeholder with the trusted 64-digit SHA-256 for that release asset. Only the keys for the selected platforms and layouts are required.

```json
{
  "version": "v0.6.0",
  "darwin_arm64_tar_sha256": "<archive digest>",
  "darwin_arm64_bin_sha256": "<bundle digest>",
  "linux_x86_64_tar_sha256": "<archive digest>",
  "linux_x86_64_bin_sha256": "<bundle digest>",
  "hosts": ["build-a", "build-b"]
}
```

By default, sync checks only the local hub and its 17 executable companions. A matching installation skips downloads. Use `--force` to reinstall. Each host keeps its layout unless you pass `--single-file` or `--tarball`. Use `--force` to switch layouts at the same version. The local directory defaults to the running hub's directory. Remotes look in `~/.local/bin` and then on PATH. An explicit `--dir` applies to every selected host.

Add remotes with `--host NAME` or `--hosts build-a,build-b`. Use `--all` for the pin's host list, falling back to `bssh hosts --json` when the list is empty or absent. Use `--remote-only` to skip local installation and `--bssh-bin PATH` to select the client. Check the host list before applying a pin.

Sync validates the selected digests before installation. It runs the native updater locally and on remotes with a hub at least as new as 0.6.0. Older or missing hubs use the separately pinned `v0.6.0` installer. For offline bootstrap, put that exact `install.sh` at the mirror root. Remote installs check the version and run `bloodtools doctor`. A changed bssh triggers a PID-preserving daemon upgrade with the target's binary. A stopped daemon produces a warning.

`--check` only compares installations, even with `--force`. JSON includes `pin_version`, `check_only`, `all_ok` and each host's platform, status, version, elapsed milliseconds and error. Exit 0 means every host is `up_to_date` or `updated`. Exit 1 means drift in check mode or a host error. Exit 2 means invalid arguments or pin data.

`--base-url` uses the updater's release layout. For offline bootstrap, also put the installer pinned in [sync_remote.blood](cli/sync_remote.blood) at the root of the `file:///` fixture. Run `sh cli/sync_e2e.sh` after building the CLI to exercise both paths offline.

### Build release assets locally

Build the hub in `cli/` and each companion from its package root, including `bgit`, with `blood build --release -o ./NAME`. Place the 18 standalone executables listed by `sh install.sh --list-tools` in one directory. Run `sh scripts/package.sh BIN_DIR OUT_DIR` on each target in a separate output directory. It creates the archive, verified single-file bundle and platform-specific `SHA256SUMS`. Combine both checksum files for the release. The script does not publish.

The remaining nine tools report `1.5.0`. Their release revisions are [`btest 820d2a57`](https://github.com/vilmerfrost/btest/tree/820d2a57d8b3b432b96b71697a88a964357fe555), [`bmerge db959f68`](https://github.com/vilmerfrost/bmerge/tree/db959f683f7873529684509fed5028da02099254), [`bcomp bcbd9b37`](https://github.com/vilmerfrost/bcomp/tree/bcbd9b37223e88d48c72fa5108b8590d03ae6e99), [`bdiff-live 1d35aab5`](https://github.com/vilmerfrost/bdiff-live/tree/1d35aab51444ad9037562ef00b53ffc925478e1e), [`bbrain 07ddaf9a`](https://github.com/vilmerfrost/bbrain/tree/07ddaf9ae4d013d840e6967d7da4f13d7b2e51ca), [`broute a0723fc6`](https://github.com/vilmerfrost/broute/tree/a0723fc6c74aaf5cc4595ce747d04f5e1182a13b), [`bsynth bc5ae1bf`](https://github.com/vilmerfrost/bsynth/tree/bc5ae1bfb9721c598588c8e1b23fafbdb486c9db), [`bssh 2f04c887`](https://github.com/vilmerfrost/bssh/tree/2f04c8873acf23e4a8fda576050313b0f5202c3c), [`bview 254ccf42`](https://github.com/vilmerfrost/bview/tree/254ccf4252ac0c4e698a384e1b2e5cc875296c15).

### Unified `bloodtools` CLI (`cli/`)

Every install ships the pure-Blood `bloodtools` hub & multi-call CLI:

```sh
bloodtools versions --json       # warm < 5 ms fleet versions & SHA-256 inventory (--no-cache to rehash)
bloodtools sync --pin bloodtools-pin.json --check --json  # exit 1 on drift
bloodtools guide                 # command examples for agents, also available as JSON
bloodtools shims status          # drop-in git, pytest, rg and jq
bloodtools list                  # status table for 17 commands and installed bpython (add --json for scripts)
bloodtools doctor                # verify PATH, tool health (bpython must import json), blood, chrome/chromium, docker
bloodtools verify                # verify SHA-256 of every embedded binary in a packed bundle
bloodtools unpack --prefix DIR   # extract & verify all embedded binaries from a single-file bundle
bloodtools mcp-config [all|bview|bbrain|bsynth|bcomp|bdiff-live|bssh|broute|bcode|bcloud|bproxy|bsandbox]
```

## License

[MIT](LICENSE) — Vilmer Frost (2026).
