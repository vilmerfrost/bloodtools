<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

**Live Showcase & Real-Time Speed Races:** **[bloodtools.bloodpkgs.org](https://bloodtools.bloodpkgs.org/)** *(generated in pure Blood)* · **Docs & Tool Directory:** **[bloodtools.bloodpkgs.org/docs/](https://bloodtools.bloodpkgs.org/docs/)** · **When to Build in Blood:** [BLOOD_FIRST.md](BLOOD_FIRST.md) · **Field Guide:** [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) · **Agent Skill:** [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md)

**bloodtools v0.7.0.1** (hub `0.7.0`) installs **23 Blood CLIs**: the hub and 22 tools, for macOS arm64 and Linux x86_64. The suite spans 24 public repositories, with three shared libraries: `bsafe`, `bcow` and `btelemetry`. It includes `bpython 0.2.0`, a Python 3.12 runtime in Blood by [Jeff Garzik](https://github.com/jgarzik/bpython) (MIT). See [Credits](#credits).

### New in `v0.7.0.1`

- **`bbrain 2.0.0`** adds `bbrain map`/`onboard` (polyglot architecture overview with `--max`), `bbrain ask` (natural-language routing with confidence tags and Explore deeper), and `bbrain list` (structured inventory for routes, tables, CLI, auth, env, jobs and tests) alongside `query`, `dupes`, `callers`, `trace`, `impact` and `can-delete`. Its MCP server exposes **10 tools** (`bbrain_ask`, `bbrain_map`, `bbrain_list`, etc.) with **`0.55 ms`** internal MCP queries.
- **`btest 2.0.1`** (`48/48` torture, `50/50` mutate-check) adds `--max-pool-rss-mb auto` (70% automatic RSS throttle + 500 MiB Python/Vitest and 1536 MiB Blood defaults), `--vitest --changed-from`, `--strict-markers`/`--strict`, `session.exitstatus` and synchronous PGID signal cleanup.
- **`broute 1.7.0`** adds `broute pick --explain`, `plan`, `doctor`, `matrix` and `sync-telemetry`, backed by a schema 10 quota cache (4096 msg-ID dedup, rolling 5h/7d expiry, cold 429 enforcement) at **`3.59 ms`** warm CLI / **`0.494 ms`** MCP.
- **`bsynth 1.8.0`** (`34/34` torture) adds `bsynth explain <HAZARD>`, compound fencing guards and Go/Rust arbitrary-receiver lock-order inversion, scanning at **`41.5M lines/s`** with **`7.0 MiB`** peak RSS.
- **`blint 2.8.0`** (`57/57` torture) adds `blint explain <RULE>`, `blint check --pack vue|ts|python|blood|docs`, `blint fix` (guarded console autofix) and cross-file broken reference detection in `blint review --base ...` (including wildcard `export *` barrels).
- **`bpython 0.2.0`** (by Jeff Garzik, MIT) reaches **`10.76×`** 4-thread / **`9.66×`** int / **`3.77×`** startup / **`3.47×`** float / **`2.31×`** JSON vs CPython 3.12 with `493/493` unit tests and persistent `--btest-worker`.
- **Suite hardening:** `bsafe 0.4.1` (`1,320/1,320` streaming parity, `329 MiB/s`), `btelemetry 0.4.1`, `bguard 3.5.1` (`97/97` torture), `bproxy 1.2.1` (`4,144 req/s`, `67k` ordered FIFO), `bedit 1.3.1` (`447 MiB/s`, `59/59` torture, displaced-original write preservation), `bgit 2.8.1` (beats Git 10/10 at 24k refs), `bcomp 1.8.1` (`0.35 ms` warm pack, streaming multiline redaction), `bcode 2.8.1` (`73/73` torture, v10 index), `bdiff-live 1.8.1` (`24.6×` cached, file/dir ancestor conflicts), `bcloud 2.8.1` (`13` MCP tools, `50 ms` on 320 Bicep files), `bview 1.8.1` (`47.5 ms` warm check, `56/56` torture), `bprep` (`20/20` tests, `18/18` torture) and `bprove` (`34/34` tests, `20/20` torture).

### Core workflows (`v0.7.0`+)

Use `bprep --tier edit --json` after an edit and `bprep --base main --json` before a commit. V07 targets < 1.0 s cold. The 100-file example takes about 7 ms cold and 6 ms warm. For V09, run `bprove --base HEAD --json -- blood test` from a Blood package with an uncommitted fix. It runs the same command against a copy-on-write base and the current checkout. Match `reviewed_tree_hash` with `head_tree_hash`. The < 1.0 s target covers proof overhead on small trees. Large checkouts and the test itself can take longer.

Use `bloodtools gate --repo . --json` for the commit checks. Select `--tier edit` or `--tier release` to change the scope. Run `blood map --hotspots --in .` inside the package. A missing stock runner can produce exit 78. Treat it as no verdict. In a renamed checkout use `bloodtools upgrade-check --boat --only btest --map my-btest-fork=btest --dry-run`. Repeat `--map` for other repositories. The dry run starts no sandbox.

The V06 index in `bsafe.index` serves bbrain, bcode, bedit, bsynth, blint, btest and bprep. Use `bbrain` 2.0.0 `map`, `ask`, `list`, `callers`, `can-delete`, `trace` and `impact` to understand codebases and follow references across stacks. `btest` 2.0.1 uses RAM-aware `--jobs auto` and `--max-pool-rss-mb auto` (70% automatic RSS throttle), a 1536 MiB default for `--blood-pkg`, Vitest 3/4/5 with `--changed-from`, migrated PostgreSQL templates, `--repeat`, `--until-fail`, `--bench` and `diff-runs`. `bguard` 3.5.0 (`v3.5.1`, `97/97` torture) adds F71 typed matchers and `--always-policy-file`. Its hot path targets 10 µs p50.

Use `bgit` 2.8.0 (`v2.8.1`, beats Git 10/10 at 24k refs) directly for `trial-merge`, `amend`, `reset --soft`, `stash` and `branch --prune-merged`. The Git shim checks `ls-files`, `for-each-ref`, `worktree list --porcelain`, combined status flags, config reads, revision queries and two-file diffs. The live replay target is 85% Blood answers with matching output and exit status.

Set `BLOODTOOLS_TRACE_ID=run-42` on related commands. Run `bloodtools stats --trace-id run-42 --by-trace --cold-only --sla-ms 1000`. Use `--warm-only` separately. Only explicit cold samples below the threshold count as compliant. `expected_miss` stays out of errors. `--by-cmd` separates pytest, unittest, venv routes, scripts, inline code and other modules. Keep venv launcher paths intact. Never retry a started test on exit 2 or 78.

Use `bloodtools guide --for-task test|edit|blood|pr|preflight|prove|all` with one task and optional `--json`. Start with the relevant card. Use `bloodtools facts --json` or `bloodtools doctor --harness` for the 23 version and health checks, pin alignment, active links, bpython capabilities, standard library imports and CLI/MCP contracts. Both accept `--pin FILE` and check `./config/bloodtools-pin.json` by default.

Keep new and edited functions at 450 lines or fewer. Only btest’s own top-level functions have a mechanical 500-line check. Use `bsafe.fixture.write_fixture_text`, `write_fixture_bytes` or `write_fixture_tree` for disposable test data. These helpers skip fsync. Keep durable writes for production data. Run `blint check --repo . --pack blood` from the package. Compiler advice counts as a finding even when `blood lint` exits 0.

Use `bloodtools stats --since 24h --until 5m --by-provider --by-session --by-day --by-outcome` for one inclusive window. With btelemetry 0.4.0, unrestricted groups reconcile to totals. `--top N` limits displayed rows and keeps the newest UTC days. Check routing with `bloodtools shim explain -- git status`. Set `BLOODTOOLS_SHIM_RECEIPT=1` for one JSON line on stderr with the predicted engine, actual engine and a fixed reason.

### Local gates and receipts

The hub discovers Blood packages and workspace members, Python tests, Node test scripts and Vitest projects under the selected folder. It skips dependency and build folders. Each step runs in the package directory. The JSON receipt includes the detected packages, command arguments, working directories, exit codes, elapsed times and a failure excerpt.

| Tier | Checks |
|---|---|
| `edit` | Run bprep, Blood check and the selected non-Blood tests. |
| `commit` | Also run Blood lint, Blood test, the blint Blood pack and a scoped bsynth scan. |
| `release` | Use the release preflight and add the docs pack. |

A source archive without Git metadata reports a skipped preflight. The gate stops on the first failure. Exit 2 means invalid input or no supported packages. A checkout can run project tests, so use trusted sources.

### Release inventory

The 23 CLIs and three shared libraries make 26 release packages across 24 repositories. The full upgrade check visits 28 build roots including the site generator and the extra bgit package. `versions --json`, `facts --json` and `doctor --harness --json` include the frozen source manifest under `release_sources`. Binary hashes describe the actual installation.

`bloodtools 0.7.0` (`v0.7.0.1`), `bprep 0.1.0`, `bprove 0.1.0`, `bgit 2.8.0` (`v2.8.1`), `bcode 2.8.0` (`v2.8.1`), `bbrain 2.0.0`, `btest 2.0.1`, `bguard 3.5.0` (`v3.5.1`), `bdiff-live 1.8.0` (`v1.8.1`), `bsynth 1.8.0`, `bedit 1.3.0` (`v1.3.1`), `blint 2.8.0`, `bcomp 1.8.0` (`v1.8.1`), `bcloud 2.8.0` (`v2.8.1`), `bsap 2.8.0`, `bjq 1.3.0`, `bview 1.8.0` (`v1.8.1`), `broute 1.7.0`, `bssh 1.7.0`, `bmerge 1.7.0`, `bproxy 1.2.0` (`v1.2.1`), `bsandbox 1.2.0`, `bpython 0.2.0`, `bsafe 0.4.1`, `btelemetry 0.4.1`, `bcow 0.3.0`. The bpython runtime is by [Jeff Garzik](https://github.com/jgarzik/bpython) (MIT).

- **`btest 2.0.1`** reruns the last failures (`--lf`, `--ff`), finds the test that breaks another one (`--bisect-order`), explains its choice (`affected --explain`), throttles worker RSS (`--max-pool-rss-mb auto`), runs `--vitest --changed-from` and starts a disposable PostgreSQL (`48/48` torture, `50/50` mutate-check).
- **`bgit 2.8.1`** beats Git 10/10 at 24k refs and prints `config`, `remote`, `ls-files`, `for-each-ref`, `symbolic-ref` and `blame` as Git does. **`bcode 2.8.1`** (`73/73` torture, v10 index) adds batch and symbol reads and dependency lookup.
- **`bbrain 2.0.0`** maps architectures (`map`/`onboard`), answers natural-language questions (`ask`), lists exact repo inventory (`list`), traces across stacks (`trace`), writes investigation briefs and serves 10 MCP tools at `0.55 ms`. **`bview 1.8.1`** (`47.5 ms` warm check, `56/56` torture) decides when a page that keeps polling is ready, and finds race conditions with `scenario`.
- **`bedit 1.3.1`** (`447 MiB/s`, `59/59` torture) edits whole symbols, renames across files and preserves displaced-original writes. **`bjq 1.3.0`** outlines the schema of a file and compares two files by meaning.
- **`bguard 3.5.1`** (`97/97` torture) compares two policies and escalates Codex hooks. **`blint 2.8.0`** (`57/57` torture) adds `explain`, `--pack vue|ts|python|blood|docs`, guarded `fix`, and cross-file broken reference detection (including `export *` barrels). **`bsynth 1.8.0`** (`34/34` torture, `41.5M lines/s` @ `7.0 MiB` RSS) adds `explain`, compound fencing guards and Go/Rust arbitrary-receiver lock-order inversion.
- **`bssh 1.7.0`** fences `sync` on both ends and reaches short-lived Boat sandboxes. **`bsap 2.8.0`** measures what a pool copy costs. **`bcloud 2.8.1`** (`13` MCP tools, `50 ms` on 320 Bicep files) summarizes plans and compares environments without showing values.
- **`bcomp 1.8.1`** (`0.35 ms` warm pack, streaming multiline redaction) indexes CI failures. **`bdiff-live 1.8.1`** (`24.6×` cached) tracks live claims and file/dir ancestor conflicts. **`bmerge 1.7.0`** reports the commits it recorded. **`broute 1.7.0`** (`3.59 ms` warm CLI / `0.494 ms` MCP) adds `pick --explain`, `plan`, `doctor`, `matrix`, `sync-telemetry` and schema 10 quota caching.
- **`bproxy 1.2.1`** (`4,144 req/s`, `67k` ordered FIFO) uses AWS-LC for TLS and replays strictly. **`bsandbox 1.2.0`** tests each kernel control against an open run.

Nothing in the usage log leaves the machine. Set `BLOODTOOLS_TELEMETRY=0` to record nothing.

### Hub and policy basics

Use `bloodtools guide` in any directory for 22 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.

`bloodtools doctor` verifies each installed tool's version and runs an offline smoke check in a temporary directory. It checks a test graph, scans C source, edits and reads text, queries JSON and initializes a Git repo. Tools that need external services or heavier setup get a help check. Doctor locates Blood, Chrome and Docker without starting them. It removes its scratch files and writes no telemetry. The probe waves share a five-second deadline for cold starts. `bloodtools doctor --json` includes the executable path in `tools[].path` and the total duration in `elapsed_ms`.

An installed tool that fails either check makes doctor exit 1. The report names the command and shows its exit code or signal and a short error when available. JSON keeps `tools[].ok` and adds `smoke` (`passed`, `failed` or `skipped`) and `optional`. `bpython` has to import `os` and `json` from its library.

`bproxy 1.2.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.2.0` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

Use `bloodtools mcp-config bproxy` or `bloodtools mcp-config bsandbox` to wrap `bcode mcp`. The default `all` includes the ten standalone servers only. Hub commands accept `--help`. Unknown and repeated flags exit 2 and name the flag. Use `--hosts a,b` for several sync destinations.

`btest 2.0.0` supports LPT sharding with `--shard K/M`, a warm fork zygote for Python child processes, `--time-scale N` for tests that sleep, and opt-in `--split-tests`. `--compact` prints only the summary and `rerun:` preserves the original flags.

Blood `0.0.30` powers all 23 CLIs and all three shared libraries on macOS arm64 and Linux x86_64. `btest` catches `50/50` planted mutations.

**bguard v3.5.0** checks commands across seven providers. The **Zero-Friction Hard-Denylist** allows valid calls by default across all seven providers. You can use `# comments`, globs, `if`, `for`, `while`, inline environment variables and `$(...)` with Git, `gh`, `npm`, `pnpm` and POSIX tools. For example, `NODE_ENV=test npm run custom` and `gh pr merge 42 --squash` pass without a rule.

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

Use `bguard dispatch --provider claude` for PreToolUse events. The firewall runs first. An allowed call returns `{}` unless a TOML `[[escalate]]` rule matches. Only the first match starts the trusted fallback. The [cold fast path](https://github.com/vilmerfrost/bguard/tree/8596d7743927d1c033447ea4dbdfffccaeb58ec3) took a median of **1.591 ms on Mac** and **0.786 ms on Linux** across 50 runs per platform.

```sh
bguard dispatch --provider claude --policy-dir DIR --escalate-cmd PATH --escalate-arg ARG
```

Use `--policy FILE` for a single policy. Match tools, paths, commands, substrings, files, directories or environment variables. Check a routing decision with `bguard explain --tool` or add `expect = "escalate"` to a `bguard test-policy` case. Neither command starts the fallback.

The hub passes stdin directly to the tool. A piped event reaches the same command through `bloodtools bguard dispatch` and the single-file bundle's `bguard` link. Packaging checks that a piped `git status` event returns `{}`.

### Other suite features

- `bssh` puts **Paste** on the first mobile keybar. It uses the Clipboard API over HTTPS and a paste prompt over HTTP. On macOS, `bssh service install --os macos --background` sets the launchd session type to `Background` so remote users can answer sudo prompts in the terminal.
- `bcomp` redacts tokens on non-verbatim stdout, even when output is too short to compress.
- `git diff | blint review --diff -` reads a patch from stdin.
- `btest --version` and `-V` print the installed version (`btest 2.0.1` in the `v0.7.0.1` bundle). Subcommand `--help` and `-h` exit 0 in `btest`, `blint` and `bguard`.

- `bloodtools sync --pin FILE` verifies the SHA-256 pin, bootstraps missing hubs and upgrades `bssh` in place. Use `--check --json` to preview a rollout. Run `bloodtools update` for a local upgrade.
- `bguard 3.5.0` runs `bguard hook --provider claude --policy-dir DIR` directly. Match tools and paths, check files and environment variables without spawning a process, and read `deny_code` on a denial.
- `broute 1.7.0` collects usage with `broute quota --live` or `broute watch --live`. Picks read a schema 1 snapshot with reset times and shared account pools. The warm benchmark took 453 µs and returned 682 B of JSON, 86% smaller.
- `btest` detects `.venv` or uses `--python PATH`. In `auto`, stock pytest confirms failing files when available. The simulator supports pgvector, roles, settings and row-level security (RLS). Native `psycopg` can also connect over TCP.

Try `bguard hook --help`, `blint review --help` or `btest pytest --help` for command-specific usage.

### Suite coverage

The links point to the source revisions in this release. Benchmark figures come from earlier Mac runs or each tool’s own README.

| CLI | What it does | Benchmark |
|---|---|---|
| [`bgit`](https://github.com/vilmerfrost/bgit/tree/85be0d79334847245596049fe13d8d71728b8fb7) | Read history, stage files with add, commit and merge trees natively. Missing targets exit 2. Use the same engine as a library, CLI or .bext extension. | 3.00 ms `init` · beats Git 10/10 at 24k refs |
| [`bcode`](https://github.com/vilmerfrost/bcode/tree/473cc39107bf2ff4d515ffa0dc21f27c8fc2a3d6) | Read, search, glob, outline and pack source files (v10 index, `73/73` torture). The MCP server exposes code_pack and checks arguments strictly. | 9.7 ms tree of 5,000 files · 2,390 B tools/list |
| [`bsap`](https://github.com/vilmerfrost/bsap/tree/1a6552eaf391928ed12d4f6436a2266cbc7b23f6) | Claim warm Git worktrees with APFS or Linux FICLONE copy-on-write clones. MIT fork of rtzll/sap. | 32.8 ms for 5,000 files with `--trust-cache` |
| [`blint`](https://github.com/vilmerfrost/blint/tree/49f7b86be1c928d8540db05708c91f5bb292d700) | Review changes before a PR (`explain`, `--pack vue|ts|python|blood|docs`, guarded `fix`, cross-file broken ref & `export *` barrel checks, `57/57` torture) and export SARIF 2.1.0. | 3–8 ms review |
| [`bguard`](https://github.com/vilmerfrost/bguard/tree/4a6b0dff61ac63a56f1dc058feb435843b309ab4) | Check PreToolUse events across seven providers (`97/97` torture). Allow everyday commands by default and block Group A plus explicit policy denies. | 2.24 ms cold dispatch on Mac |
| [`bcloud`](https://github.com/vilmerfrost/bcloud/tree/77ef5f83fa4691600cbfff3c36a770ab6f245c1a) | Inspect PostgreSQL, Docker, Bicep and .env files from the CLI or 13 MCP tools. PostgreSQL uses SCRAM and traces view columns to base tables for redaction. | 50 ms on 320 Bicep files · 0 bytes leaked |
| [`bproxy`](https://github.com/vilmerfrost/bproxy/tree/321b54e52ebd03367080d6ecc02bff0b384d1a33) | Record and replay agent calls, break loops and export quota (`67k` ordered FIFO). | 4,144 req/s HTTP/SSE · MCP stdio |
| [`bsandbox`](https://github.com/vilmerfrost/bsandbox/tree/49c03be1a52e1a619d477ac0be359b8014164963) | Apply kernel filesystem and network policies. | Seatbelt or Landlock and seccomp |
| [`bedit`](https://github.com/vilmerfrost/bedit/tree/b0870330206a9f70401e31eb905a69df53079904) | Create files, edit text, lines or symbols, and rename in many files at once (`59/59` torture, displaced-original write preservation). A failed batch changes nothing. | 447 MiB/s · 2.1 ms one file · 0.28 ms MCP |
| [`bjq`](https://github.com/vilmerfrost/bjq/tree/4238e92e88f65bdb360aec0f4cfca46a518c6e06) | Query and edit JSON, JSONL, TOML and YAML with the jq language. | 4.0 ms for 10,000 lines · jq took 17.2 ms |

### Shared Libraries

These Blood packages are source dependencies. They add no commands and require no Python.

- [`bsafe`](https://github.com/vilmerfrost/bsafe/tree/66326db0a7387d1e6336007b6783b87f23225165) (`v0.4.1`, `1,320/1,320` streaming parity, `329 MiB/s`) provides a `.Fs`-only secret fence, a TOCTOU-pinned reader, V06 `bsafe.index` and a redactor. `CompiledFence` prepares extra rules once for code that walks folders.
- [`bcow`](https://github.com/vilmerfrost/bcow/tree/f28baa02a8dd3a4c9e85d8f3233e2f0e7037311e) uses a small C11 shim for APFS `clonefile` and Linux `FICLONE`.
- [`btelemetry`](https://github.com/vilmerfrost/btelemetry/tree/f826017df245b5faca62a52fab8d761d337dd74c) (`v0.4.1`) records local CLI usage. Source builds need a C11 compiler for its peak RSS shim. The pinned dependency uses `.Clock`, `.Env`, `.Fs` and FFI.

### Local usage statistics

```sh
bloodtools --help                        # list all stats filters and groups
bloodtools stats --help                  # see time formats and examples
bloodtools stats                         # last seven days, grouped by tool
bloodtools stats --days 0 --by-project   # all available history, plus project groups
bloodtools stats --since 2h --by-cmd --top 10            # the commands that ran most in two hours
bloodtools stats --since 2026-01-05 --until 1d --errors-only --by-error
bloodtools stats --by-model --by-account --provider example --exclude-tmp
bloodtools stats --tool bcode --project demo --json
bloodtools stats --reset --before 30d    # drop old rows, or --reset --tool NAME for one tool
bloodtools stats --file ./calls.jsonl --reset
```

`--since`, `--until` and `--before` take a span (`30m`, `6h`, `7d`, `2w`), Unix seconds or a UTC date. All filters apply together: `--tool`, `--project`, `--model`, `--account`, `--provider`, `--session`, `--worktree`, `--kind tool|shim|fallback`, `--outcome ok|error|expected_red|refused|timeout|fallback`, `--errors-only` and `--exclude-tmp`, which leaves out scratch folders. `--by-cmd`, `--by-error`, `--by-project`, `--by-model`, `--by-account`, `--by-provider`, `--by-session`, `--by-day` and `--by-outcome` add groups. JSON includes `window_since_ts`, `window_until_ts`, `top_n` and `reconciliation`. Both bounds use the same clock reading. With `top_n` zero the groups are complete. Error tables only show failures.

The hub records completed calls, including stats queries, except for doctor and facts. Each local JSONL record holds the timestamp, tool, known command, project basename, elapsed time, peak RSS, stdout byte count, token estimate and exit code. A program that starts the tools can also set `BLOODTOOLS_TELEMETRY_MODEL`, `BLOODTOOLS_TELEMETRY_ACCOUNT`, `BLOODTOOLS_TELEMETRY_PROVIDER`, `BLOODTOOLS_TELEMETRY_SESSION` and `BLOODTOOLS_TELEMETRY_WORKTREE` to short lower-case labels. One record is at most 512 bytes. The writer omits arguments, full paths and output content. Counts cover each process's own stdout writes. A dispatched child inherits stdout and accounts for its own writes if instrumented.

Project basenames can identify sensitive work. Set `BLOODTOOLS_TELEMETRY=0` or `BLOODTOOLS_NO_TELEMETRY=1` to disable recording. Set `BLOODTOOLS_TELEMETRY_FILE` to a dedicated file in a trusted directory. Otherwise the log is `$XDG_CACHE_HOME/bloodtools/telemetry.jsonl` or `~/.cache/bloodtools/telemetry.jsonl`. The writer rotates at 10 MiB and retains one backup.

`stats` reads the rotated and current logs and scans both for shim fallback reasons. It handles legacy Python and shim labels in memory. When a shim passes calls on, `stats` compares Blood calls with fallbacks and lists up to three reasons per tool.

```text
Shims: git 12 Blood / 3 fallback (80%) · pytest 8 Blood / 1 fallback (89%) · rg 5 Blood / 2 fallback (71%) · jq 3 Blood / 1 fallback (75%)
```

JSON then also holds `shims`, with `name`, `blood_tool`, `blood_calls`, `fallback_calls`, `hit_rate_pct` and `top_fallbacks` (each with `reason` and `calls`) for each tool. Without fallbacks in the log both outputs stay as they were. The Blood numbers count every logged `bgit`, `btest`, `bcode` and `bjq` call, so direct calls are in them too. When Blood ran inside a shim call and the shim then passed that call on, it counts only as a fallback. `stats` groups retry candidates by project, route, model, account, provider, session and worktree, then checks the time and duration. Legacy entries lack a reason and use log order. A direct call to the same command in the same second can still match. The breakdown follows `--days` and `--project`, and respects session and worktree filters. `--kind`, `--outcome`, `--errors-only` and tool filters other than `bshim` suppress this comparison.

`--file PATH` selects a log for reading or reset. Filters intersect. JSON always includes `by_tool` and `by_project`. Each group shows calls, nonzero exits, p50 and p95 wall time in ms, median and maximum peak RSS in MiB, total stdout bytes and estimated tokens. Each call contributes one estimated token per four bytes, rounded up. Projects with the same basename share a group.

**`--reset` removes the entire selected file and its `.1` backup.** With `--tool NAME` or `--before WHEN` it removes only those rows. When resetting the active log, the reset call starts the new log. Use `BLOODTOOLS_TELEMETRY=0 bloodtools stats --reset` to leave it empty.

### Drop-in shims

Run `bloodtools shims enable` to link all six commands. Use `--tools` to choose a subset.

```sh
bloodtools shims enable                       # links the names in ~/.local/share/bloodtools/shims, prints the PATH line
export PATH="$HOME/.local/share/bloodtools/shims:$PATH"
bloodtools shims status                       # which binary each name reaches (add --json)
bloodtools shim explain -- grep -n main a.c   # where one call goes and why, without running it (add --json)
bloodtools shims disable                      # removes only links to bloodtools
```

`shim explain` prints the route (Blood or the real tool), the program with its translated arguments, a one-word reason and the label in the log. It takes the same decision as the shim, with the same code.

Each shim is a symlink to `bloodtools`. There are no wrapper scripts and `enable` edits no shell file. Every call that Blood cannot answer exactly becomes the real binary through `execve`, so streams, signals and the exit status are its own.

| You type | Goes to Blood | Goes to the real tool |
|---|---|---|
| `git` | With `bgit 2.8.0`: `init`, `rev-parse`, noninteractive `add`, `status`, `status --short` / `--porcelain` with `-b`, `-z`, `-u*`, `--no-renames` or `--ignore-submodules=all`, `merge-base` with `--all` or `--is-ancestor`, `branch --show-current`, `diff --stat`, `--numstat`, `--name-status`, `--name-only` or `--check` with ranges and literal paths, `show REV`, `show REV:PATH`, summaries and `show --no-patch --format=%s`, and the reading forms of `config`, `remote`, `symbolic-ref`, `for-each-ref`, `ls-files`, `worktree list` with optional `--porcelain`, and `diff FILE FILE` for two unambiguous worktree files | Interactive staging, a `-c` that could change the answer, unsupported flags, `log`, plain `diff`, annotated tag and merge presentations, unsafe colour or whitespace settings |
| `pytest` | `btest pytest` with supported flags, including `-k 'login and not slow'`, `-x` and `--exitfirst`. A selection with no matches exits 5 | `--tb`, `--cov`, parametrized node IDs, settings that select tests or change verdicts (`addopts`, `testpaths`, `filterwarnings` and similar), and unsupported flags |
| `grep` | Inside the shim, without a second program: named text files and piped input, literals and regular expressions, with `-n -i -E -F -G -q -v -c -l -L -h -H -w -x -o -s`, `-m N`, `-e PATTERN`, `-A`, `-B`, `-C` and `--`. No match is exit 1, also without grep | `-r` and `-R`, back-references, `-P`, binary data, files over 16 MiB, hard links, names that look like secrets, and mixes that GNU and BSD grep read differently |
| `rg` | The same for one named file or piped input | Directories, several files (`rg` prints them in no fixed order), `-o` with alternatives, types, `--json`, `--replace` and other flags |
| `python3` | Optional `-u` and `-B` before noninteractive `-m pytest` with the pytest guards or `-m unittest` with modules or `tests/test_*.py`, `-v`, `-f` or `--failfast`. Test output uses the btest reporter. Without a real `python3` on PATH, the bundled `bpython` runs everything | Scripts, inline code, other modules, discovery, custom `PYTHONPATH`, conftest hooks for pytest and ambiguous `-k` selectors. Only digits and underscores share unittest and btest matching rules. |
| `jq` | `bjq 1.3.0` for JSON, JSONL and raw input, `-rcsneSMjRa`, `--raw-output0`, `--tab`, `--indent 1..7`, `--arg`, `--argjson`, `--rawfile`, `--slurpfile`, `--args`, `--jsonargs`, `--` and `-f FILE` | `--indent 0` (jq keeps line breaks), terminal output, color requests, streaming mode, modules, YAML or TOML filenames, editing or schema commands, unsupported options and rejected queries |

The suite installs `bgit`, `btest`, `bcode`, `bjq` and `bpython` beside the hub. Keep real git, pytest, rg, jq, grep and python3 on PATH too. Use `--tools git,grep,rg` to link only some names.

**How much Blood answers.** `cli/shims_parity.sh` compares stdout, stderr and exit status, with a 90% Git target. On macOS arm64, 29,302 calls matched and Blood answered 19,301 of 21,365 Git calls (90.34%). `cli/shims_parity.sh live` runs 42 read-only patterns on the current checkout. On macOS arm64 all 42 matched and Blood answered 38 (90.48%). The replay weights each pattern once. Use `bloodtools stats` to measure the share for your own workload.

**Secrets.** Before the shim reads a file for `grep` or `rg`, the fence of `bsafe` checks the name and its target. A fenced file goes to the real tool unread.

**Piped input.** The shim searches a pipe as it arrives. When it meets something it cannot judge, such as binary data, the real tool gets every byte from the start.

The shim saves piped JSON in a private temporary directory and waits for the query to finish before printing results. This lets jq reread the input after a failed attempt. Use `BLOODTOOLS_SHIM_JQ=0` for a continuous feed. Once btest starts, the shim returns its output and exit status exactly once.

Git routes accept repeated `-C DIR`, `--no-pager` / `-P`, `--no-optional-locks` and a `-c` that cannot change the answer: `core.quotepath`, `core.fsmonitor=false`, `core.pager`, `gc.auto`, `credential.helper` and colours turned off. Use [bgit 2.8.0](https://github.com/vilmerfrost/bgit/tree/5bd05a81d94407029a793f73423efec0121b298a) beside the hub or on PATH. The shim holds both streams until bgit answers. On exit 2 or 4, `rev-parse` discards both streams and retries with Git, even after partial output. For `init` and `add`, those exits require empty stdout to retry. Git receives the original arguments and the shim records one `git-fallback:<verb>` row. Any other `-c`, `GIT_DIR`, `GIT_WORK_TREE` or `GIT_INDEX_FILE` goes straight to Git.

- `git init` takes `-b` / `--initial-branch`, `--bare`, `-q` / `--quiet` and a directory. Git handles templates, shared repositories, separate Git directories, object formats and conversion of a checkout's Git directory to bare (bgit exit 3). Without `-b` or a global `init.defaultBranch`, Git makes the new repository, because its first branch depends on how it was built. bgit creates no sample hooks.
- `git rev-parse` resolves revisions and reports repository paths, including in linked worktrees. Use `--path-format=absolute`, repeated `--git-path PATH`, `--show-prefix`, `--show-cdup`, `--is-inside-git-dir`, `HEAD:file`, `@{u}` or `@{upstream}`. Git handles ranges, reflogs and `--`. Exit 128 and a quiet verification failure (1) are final answers.
- `git add` supports files, folders, `--`, `-A`, `-u` and `-f`. Git reports an explicitly ignored single file with exit 1. Fence refusals and mixed or forced add refusals stay final. For broad selections bgit lists withheld files. Git handles interactive options, alternate indexes and unsupported filters.

Everything but the long `git status` works from subdirectories. The shim accepts automatic color and leaves forced color to Git. A setting counts only for the commands that read it, so `status.*` does not stop `diff --name-only`. Settings that affect output, possible renames, conflicts and submodules can force a fallback. The shim follows `[include]` and matching `gitdir:` or `gitdir/i:` includes through four levels. Missing includes, unknown conditions and deeper chains go to Git. `diff --stat` uses bgit’s 80-column graph. Git handles ambiguous renames, custom whitespace, forced colour and short terminal status with branch counts or NUL delimiters. Use `--format=%H`, `%h`, `%s`, `%an`, `%ae` or `%B` with `show --no-patch`.

jq filters can use interpolation, comments, formatting, regex flags `m` and `l`, reductions and error handling. Use `-` among input files to read stdin. The shim saves piped data for retries, including `-n` with `input` or `inputs`. Under `-e`, explicit `halt_error` codes take precedence. Embedded NUL in `--raw-output0` exits 5.

`shims status --json` names the active switch in `shims[].off_by`. `shims enable` reports when its directory is already first on PATH.

- **Off switches** include `BLOODTOOLS_SHIMS_OFF=1`, `BGIT_OFF=1`, `BTEST_OFF=1`, `BCODE_OFF=1` (`grep` and `rg`) and `BJQ_OFF=1`. For a single command use `BLOODTOOLS_SHIM_GIT=0`, `BLOODTOOLS_SHIM_JQ=0`, `BLOODTOOLS_SHIM_GREP=0` or `BLOODTOOLS_SHIM_PYTHON=0`.
- **`BLOODTOOLS_SHIM_BPYTHON=1`** sends `python3 -c CODE` and `python3 FILE.py` to `bpython` next to a real interpreter. The program may import only plain modules of the standard library. Virtual environments, `PYTHON*` variables, C extensions, packages and other flags stay with the real one. It is off by default, because a program with effects cannot run twice, so a wrong guess would have no second try.
- `BLOODTOOLS_SHIM_GREP_DIRS=1` permits `-r` or `-R` for a directory with a single regular leaf.
- **`BLOODTOOLS_SHIM_RG_DIRS=1`** also sends directory searches to `bcode`. **It skips files that `rg` shows:** binary files, files over 2 MiB, hard links and names that look like secrets. It also ignores `.ignore` files. That is why it is off by default.
- **`BLOODTOOLS_SHIM_GIT_COMMIT=1`** sends `git commit -m` to `bgit`, which runs **no Git hooks**. Off by default.
- **Nested calls** bypass Blood from depth 2 and stop at 8 with exit 126. Python always follows PATH order and keeps the venv symlink. Other nested calls prefer `/usr/bin`.
- **Cost:** a passthrough adds one process start, about 1.2 ms on Apple Silicon. A `grep` that the shim answers takes 2.3 ms in all (median). `git status` through `bgit` took 4.4 ms, against 5.2 ms for Git.
- **Downgrades** require `bloodtools shims disable` before installing a hub that lacks any enabled name.
- **Telemetry** records one `bshim` row with a fixed label such as `git-fallback:log` or `grep-fallback:regex`. It stores no arguments or paths. Older labels count as `legacy`. An `execve` row measures the shim and records exit 0. For non-UTF-8 arguments the shim waits and records the child exit status. Answers appear as `bcode/grep`, `bcode/rg`, `bgit/git-status`, `btest/python3` and so on, once per call. An attempt that Blood gave up is no row of its own. Set `BLOODTOOLS_TELEMETRY=0` to disable recording.

With git, rg, jq, grep, python3 with pytest and the suite on PATH, run `cli/shims_e2e.sh` after a build. It includes the matrix of `cli/shims_parity.sh`. Set `BLOODTOOLS_BIN` to the absolute path of a scratch hub.

### Linux gates in Boat

Two maintainer commands run in [Boat](https://boat.dev) Linux sandboxes. They cost money, so both need `--boat`, and `--dry-run` starts nothing.

```sh
bloodtools upgrade-check --boat --repos-dir ..           # blood check, lint and test for 28 build roots in 24 repositories
bloodtools upgrade-check --boat --only bjq,bedit --jobs 2 --json
bloodtools ship --boat --repos-dir .. --out ./dist       # build, pack, compare and rehearse the Linux release
```

- **Checkouts** lie side by side below `--repos-dir`. Only commits are tested. A public commit is fetched in the sandbox by its SHA, any other is uploaded with a SHA-256 check. A checkout with changes is blocked. Work starts once the home folder of the sandbox lies on its own disk.
- **`upgrade-check`** ends each failure with a replay recipe: repository, commit, snapshot, command, exit status, seed, shard and symptom.
- **`ship`** builds the 23 commands in one sandbox. A second one, which never saw their sources, installs the archive and the bundle and runs `shims_e2e.sh` and `sync_e2e.sh`. It tags and publishes nothing.
- **Cleanup:** every sandbox is deleted, also after a failure, Ctrl-C or a killed hub, and Boat has to confirm it. The report lists the deletion IDs. A sandbox also ends by itself after two hours.
- **Exit status:** 0 passed, 1 failed, 2 wrong call, 3 no verdict or a sandbox left behind. A lost connection is never a pass.

### Hub and existing commands

- **`btest 2.0.1` (`48/48` torture + `50/50` mutate):** `--max-pool-rss-mb auto` (70% automatic RSS throttle), `--vitest --changed-from`, `--strict-markers`/`--strict`, `session.exitstatus`, synchronous PGID signal cleanup, `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>` affected-test selection, `--progress-jsonl` live streaming, and `cache merge` across shards.
- **`bmerge`:** `--overlap-strategy split` with transitive `--depends`, `--branch-meta` commit trailers, `verify-remote` CAS pre-flight, and `rollback --sync-worktree` with linked worktree check.
- **`bcomp 1.8.1`:** `0.35 ms` warm pack, streaming multiline redaction, native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`), `--session <id>` delta (`-98.7%`), `pack --slices`, and NDJSON/NUL bypass.
- **`bdiff-live 1.8.1`:** `24.6×` cached, file/dir ancestor conflicts, `export-active --json`, `--merge-remote` multi-host conflict detection, `MIGRATION_COLLISION`, and extended `MANIFEST_CONTENTION`.
- **`bbrain 2.0.0`:** `map`/`onboard` (`--max`), `ask` (natural-language routing), `list` (inventory), `query`/`dupes`/`callers`/`trace`/`impact`/`can-delete`, 10 MCP tools (`0.55 ms` internal MCP query), automatic index on the first query, one index for linked worktrees, `status`, `< 50 ms` git-watermark refresh (`--full`), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, and `REMOVED` detection.
- **`broute 1.7.0`:** `3.59 ms` warm CLI / `0.494 ms` MCP, `pick --explain`, `plan`, `doctor`, `matrix`, `sync-telemetry`, schema 10 quota cache (4096 msg-ID dedup, rolling 5h/7d expiry, cold 429 enforcement), pure-quality skill routing (0% cost penalty), multi-account failover, T3 SQLite + outcomes snapshot, per-account pooling, `claude-fable-*` exclusion, `quota --remote`, and burn-rate ETA.
- **`bsynth 1.8.0` (`34/34` torture):** `bsynth explain <HAZARD>`, `41.5M lines/s` @ `7.0 MiB` peak RSS, compound fencing guards, Go/Rust arbitrary-receiver lock-order inversion, `STALE_ASYNC_RESPONSE` for web code, automatic `--base`, whole-file default `pr-check`, opt-in `--changed-lines-only`, and audited non-CRITICAL `# bsynth-ok: <reason>` suppressions.
- **`bssh 1.7.0`:** `0.49 ms` PTY resume, `known_hosts` TOFU, `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all`, non-TTY `stdin` EOF, `--policy <toml>` (`exit 77`), outbound phone relay / Face ID Passkey, and zero-bloat Red & Black Web/PWA UI.
- **`bview 1.8.1` (`56/56` torture):** `47.5 ms` warm check, parallel sessions, strict JSON fields, self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diff, and slim `5.9 KB` MCP `tools/list`.
- **`bloodtools` CLI (`v0.7.0.1`)** inventories all 23 CLIs in one process. Warm runs target `< 5 ms`.

Run `bloodtools versions --json` for one inventory of the running hub and its 22 companion tools (omit `--json` for text). Warm runs reuse hashes and versions from `$XDG_CACHE_HOME/bloodtools/versions-cache.json` (default `~/.cache/bloodtools/versions-cache.json`) validated by resolved path, file identity, size and nanosecond timestamps. Pass `--no-cache` to rehash every binary.

In single-file mode the inventory hashes each embedded tool separately. `bguard` now reports its own version. The hub recognizes tools that store the version apart from their name by a list of known releases, and older `blint` and `bguard` builds by their help text. It marks those rows with `version_source: "catalog"`. Check SHA-256 to distinguish custom builds.

Ten tools expose stdio MCP servers (`bview`, `bbrain`, `bsynth`, `bcomp`, `bdiff-live`, `bssh`, `broute`, `bcode`, `bcloud`, `bedit`). The existing commands retain their per-tool kill switches (`BVIEW_OFF=1` exits `78` except `--version`/`doctor`; `BSSH_OFF=1` exits `78` on `exec`/`up`/`run`/`ping` while `status`/`doctor` still run; `BTEST_OFF=1` falls back to stock `python3`/`pytest`/`bash` for `run`/`pytest`/`selftests` (`shard`, `canary` or a missing runner exit `78`, never silent `0`); `BSYNTH_OFF=1` disables `pr-check`/`nightwatch`/MCP only, not `scan`; `BDIFF_OFF=1` or `BDIFF_LIVE_OFF=1` disables `claim-check` (exit `0`, valid JSON under `--json`) & MCP only, not `scan`; `BMERGE_OFF=1` makes `apply`/`rollback` report `REFUSED_OFF` and exit `0`, not `plan`/`bisect`; `BROUTE_OFF=1` disables `pick`/MCP only, not `spin-check`/`quota`; `BCOMP_OFF=1` passes through the wrapped exit code; `BBRAIN_OFF=1` disables MCP only; `bpython` has no kill switch).

## Existing command benchmarks

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`bprep`** | [Local package](bprep/README.md) | Manual preflight | About 7 ms cold on 100 changed files · `20` unit tests · **`18/18` torture PASS** |
| **`bprove`** | [Local package](bprove/README.md) | Two manual test runs | About 115 ms cold overhead for 400 files · `34` unit tests · **`20/20` torture PASS** |
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3`, `pytest`, `sandbox-exec`, Bash `selftests`, `linux-canary` & cold E2B shards | **Stages 1–7B (`v2.0.1`):** **`22,494`** real outcomes verified across `1,271` modules (**`0`** false greens) · **`240x`–`581x`** native macOS Seatbelt pool · **`141.6x`** warm AST cache · **Stage 2–5 `bpy`** pure-Blood Python VM (`libpython_loaded=false`, `9 MB` RSS) · **Stage 3 `bpy-aot`** **`13.4x–36.7x`** native speedup, **`--chaos`** (`time.sleep(5)` in **`0.17 ms`**), & **`btest watch`** · **Stage 4–6** E2B portable warm cache (`2.9 KB` -> `0 ms` hit), **`315.4x`** `selftests` discovery (`7.5 ms`), pure-Blood Postgres Wire v3 Turbo `SAVEPOINT`/rollback + `--jobs 8` (**`12.4x–31.7x`** faster cold PG17, **`1,176x–1,957x`** warm) · **Stage 7B** persistent `bpython` worker pool + `bpy_pg` bridge, `--max-pool-rss-mb auto` (70% auto RSS throttle), `--vitest --changed-from`, `--strict-markers`/`--strict`, `session.exitstatus`, synchronous PGID signal cleanup, `--cache-shared` WAL, `--progress-jsonl`, `--compact` (`-89%` to `-97%`), `--flake-check`, & `--strict-blood` · `50/50` mutations · **`48/48` torture PASS** |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell/MCP dumps, full-file reads & Turn-0 wallpaper | **`1.28 GB/s`** 5-provider auditor · **`0.35 ms`** warm pack · streaming multiline redaction · **`99.87M`** raw / **`4.35B`** context tokens saved over 14d at **`56.9 µs`** (`0` cache busts) · native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`) · `--session <id>` delta (**`-98.7%`**) · **`-96.3%`** `pack --slices` task capsules · **`-77.0%`** `turn0-export` · JSON / NDJSON / NUL bypass (`--force-compress` overrides) · 32 MiB RAM cap per stream · **`21/21` torture PASS** |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | Searches the **Linux kernel (`1,001,463` items, `35M` LOC, `11.49M` postings) in `3.19 ms` (`12.16 MB` RAM)** & **VS Code (`174,335` commits) in `5.91 ms`** · `map`/`onboard`, `ask`, `list`, `query`, `dupes`, `callers`, `trace`, `impact`, `can-delete` · **10 MCP tools (`0.55 ms` internal MCP query)** · **`< 50 ms`** git-watermark refresh (`--full`) · capped top-level `"warnings"` (+ `warnings_omitted`) · `--workspace-config` · `REMOVED` & `Done != Live` detection · `0.95 ms` under 600-process WAL storm (`0` lock errors) · `index --jsonl` · **`51/51` torture PASS** |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock/TOCTOU races | **`41.5M lines/s`** @ **`7.0 MiB`** peak RSS · **`1.05M–2.41M` chaos timelines/sec** · `bsynth explain <HAZARD>`, compound fencing guards, Go/Rust arbitrary-receiver lock-order inversion · scans **VS Code (`3.15M` LOC) in `566 ms` (`33.2 MB` RAM)**, **CPython (`408k` LOC) in `202 ms`**, & **Linux (`72k` files) in `487 ms`** · whole-file default `pr-check` + opt-in `--changed-lines-only` + audited non-CRITICAL `# bsynth-ok: <reason>` · **`0.04 ms`** MCP `check_file` · `--sarif` 2.1.0 · E2E `nightwatch` · **`34/34` torture PASS** |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`24.6×`** cached · **`0.12 ms`** (`119 µs`) cached `claim-check` (`~20 ms` live `--repo`) · file/dir ancestor conflicts · `export-active --json` + `--merge-remote` multi-host sync · `MIGRATION_COLLISION` & extended `MANIFEST_CONTENTION` · scans **`155` active worktrees (`272k` files, `7.6M` auto-merges) in `4.56 s`** (`0` hangs) · survived **`24,567` concurrent live reads** (`57–96 µs`) · `29 µs` MCP · **`17/17` torture PASS** · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · `--overlap-strategy split` (transitive `--depends`) · `--branch-meta` trailers · `verify-remote` CAS · **`2.41x`** parallel bisect (`--jobs 4`) · atomic **`315 ms`** CAS `apply` & **`40 ms`** `rollback --sync-worktree` (+ linked worktree check) · **`13/13` torture PASS** |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing, 429 walls & spinning agents | **`broute 1.7.0`:** **`3.59 ms`** warm CLI / **`0.494 ms`** MCP (`453 µs` cached pick) · `pick --explain`, `plan`, `doctor`, `matrix`, `sync-telemetry` · schema 10 quota cache (4096 msg-ID dedup, rolling 5h/7d expiry, cold 429 enforcement) · pure-quality skill routing (**0% cost penalty**) · multi-account failover + per-account pooling · T3 SQLite + outcomes snapshot · `claude-fable-*` exclusion · `quota --remote` + burn-rate ETA · **`644 MB/s`** fleet miner (`13.1 MB` RAM) |
| **`bssh`** | [vilmerfrost/bssh](https://github.com/vilmerfrost/bssh) | Cold `ssh`, slow `rsync`, fragile tunnels & heavy brokers | **`bssh 1.7.0`:** **`39 µs`** Ed25519 + ChaCha20-Poly1305 tunnel (`3.91 MB` idle RAM) · **`0.49 ms`** PTY resume · `known_hosts` TOFU · `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all` · non-TTY `stdin` EOF · `--policy <toml>` (`exit 77`) · outbound phone relay / Face ID Passkey · zero-bloat Red & Black Web/PWA UI · **`99.92%`** remote log compression · hard `--timeout` (`exit 124`) · **`39/39` torture PASS** |
| **`bview`** | [vilmerfrost/bview](https://github.com/vilmerfrost/bview) | Heavy Playwright/Node runtimes, 40k-token DOM dumps & focus-stealing browser windows | **`47.5 ms`** warm check · **`4.5 MB`** binary · **`2.91 MB`** idle daemon RSS · invisible 10-agent Chrome pool · self-healing `suggested_refs` + `auth_redirected` · zero-image clean `--baseline --diff-only` + **`<= 60 KB`** cropped WebP diff · slim **`5.9 KB`** MCP `tools/list` · **`-98.8%`–`-99.5%`** compact map/check receipts · **`34,492 req/s`** safe 50-VU load tester · blind 1Password login + `2 ms` `auth-clone` · **`56/56` torture PASS** |
| **`bpython`** | [vilmerfrost/bpython](https://github.com/vilmerfrost/bpython), a fork of [jgarzik/bpython](https://github.com/jgarzik/bpython) by Jeff Garzik (MIT) | A Python installation on machines that have none, and cold test workers | Free-threaded pure-Blood Python 3.12 · **`10.76×`** 4-thread / **`9.66×`** int / **`3.77×`** startup / **`3.47×`** float / **`2.31×`** JSON vs CPython 3.12 · **`493/493`** unit tests · **`22,670`** passing CPython `Lib/test/` cases (`311/313` suites 100% OK) · persistent `--btest-worker` · one 11 MB binary with its library in `share/`, linked to nothing from Homebrew · no `ctypes` and no CPython C extensions |

## Live Benchmarks

The [live speed race](https://bloodtools.bloodpkgs.org/#speed) compares eight workloads in real time. Four were timed on the `v0.6.5` Mac release binaries, process start included: 400 `btest` tests that each start Python (296 ms vs 4.83 s for `python3 -m unittest`), a 5,000-file `bsap clone --trust-cache` (32.8 ms vs 773 ms for `cp -R`), `bgit init` (3.00 ms vs 7.50 ms) and a cold `bguard dispatch` (2.24 ms vs 14.5 ms for a minimal Python hook). The other four keep their published measurements. A bar runs for the time on its label, and for 1 ms when that is shorter. The `bcomp` example shows one call and the estimated time to process all 8.46 GB at 1.28 GB/s.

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
                 ──▶ bgit, bcode, bjq (inspect code, history and data) + bsap (claim a worktree)
  While coding   ──▶ bedit  (atomic edits by text, line or symbol)
                 ──▶ bcomp  (10.8 ms -96% task capsule + 57 µs 5-provider filter + JIT Turn-0 rules)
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

The installer verifies SHA-256, installs all 23 CLIs in `~/.local/bin` and puts the library of `bpython` and the license notices in `~/.local/share/bloodtools`. Prebuilt installations need no compiler or `sudo`.

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh
```

### Single-File Drop-In (E2B Sandboxes, Containers & VPS)

Downloads the single self-contained `BLDTLS02` multi-call executable (`bloodtools`) and symlinks the 22 companion commands to it (extracts each tool once on first use into `${XDG_CACHE_HOME:-$HOME/.cache}/bloodtools/<sha12>/<tool>` with SHA-256 verification, for `bpython` with its library):

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --single-file
```

### Options & Building From Source

```sh
# Install specific tools or a custom prefix
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --prefix /usr/local/bin --tool btest --tool bview

# Build from source (automatic fallback on unsupported architectures; requires Blood 0.0.30+ & git)
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --from-source
```

### Pin a release

`--sha256 HEX` overrides `BLOODTOOLS_SHA256`. Supply exactly 64 hexadecimal digits from a trusted source for the selected version, platform and asset. The tar archive and single-file bundle have different digests. The installer compares the pin directly before extraction or installation. Without a pin it verifies against the release's `SHA256SUMS`. Pinned installs reject `--from-source` and disable source fallback.

```sh
# Use the trusted digest for this platform and archive
sh install.sh --version v0.7.0 --sha256 "$ARCHIVE_SHA256"
```

`--prefix` names the binary directory. The library of `bpython` goes to `share/bloodtools/bpython/stdlib` beside that directory, so `/usr/local/bin` gets `/usr/local/share/bloodtools`. The installer reports success only after `bpython` runs `import json`, and it never replaces a folder there that is not a Python standard library. `--with-bpython` still works and changes nothing.

Run `sh install.sh --uninstall --prefix DIR` to remove the unchanged binaries, links and library files listed in `DIR/.bloodtools-install`. This leaves modified files and caches in place. Run `sh tests/install.sh` for offline checks.

For a pinned prebuilt install, add `--base-url URL` to use an HTTPS release mirror or a `file:///absolute/path` fixture. Put the asset under `download/vX.Y.Z/` at that root. The installer requires `--sha256` or `BLOODTOOLS_SHA256` with this option.

### Update all 23 commands

For the first upgrade from `v0.6.7` or older, rerun the installer. Those hubs check for a smaller roster and refuse this release. The other way round, this hub refuses releases before `v0.6.8`: install those with `install.sh --version`.

```sh
bloodtools update --check --json
bloodtools update
bloodtools update --version vX.Y.Z --sha256 "$ASSET_SHA256" --dir "$HOME/.local/bin"
```

On macOS arm64 and Linux x86_64, `--check` reports the current and target versions, platform, mode, directory and asset without writing files. By default the hub follows the latest GitHub release redirect. Use `--version vX.Y.Z` to select a tag. An equal version skips installation unless you pass `--force` or `--sha256`.

The default directory contains the resolved hub executable, with `$HOME/.local/bin` as a fallback. Use `--dir DIR` to override it. Links to the hub select single-file mode. Use `--single-file` or `--tarball` to change layout. The updater replaces the library of `bpython` as a whole and leaves the installer's uninstall record alone.

System curl handles HTTPS. Blood verifies the exact asset against `SHA256SUMS` and any additional 64-digit hex pin, then checks all executables and library files before installation. It refuses an archive or bundle with links, duplicate names, unknown names, or paths that leave the release folder. Use an independently trusted pin to protect against a compromised mirror. Each file or link swaps atomically. A failed swap rolls back earlier changes. A power loss can interrupt the sequence. Check for an active update before inspecting a leftover private `.bloodtools-update` directory.

`--base-url URL` names a trusted HTTPS releases root. For offline tests, use `file:///absolute/path` with a `latest` text file containing the tag and `download/vX.Y.Z/` containing the asset and `SHA256SUMS`. Invalid arguments exit 2. Download, verification and installation failures exit 1.

### Sync a pinned release across hosts

The hub includes `bloodtools sync` since `v0.6.0`. Run `bloodtools sync --help` for options. It needs no Python. Run it from a separate controller if the pinned release predates this command. Pass `--dir DIR` to target the installed suite.

```sh
bloodtools sync --pin bloodtools-pin.json --check --json
bloodtools sync --pin bloodtools-pin.json --hosts build-a,build-b
bloodtools sync --pin bloodtools-pin.json --all --remote-only
```

Replace each placeholder with the trusted 64-digit SHA-256 for that release asset. Only the keys for the selected platforms and layouts are required.

```json
{
  "version": "v0.7.0",
  "darwin_arm64_tar_sha256": "<archive digest>",
  "darwin_arm64_bin_sha256": "<bundle digest>",
  "linux_x86_64_tar_sha256": "<archive digest>",
  "linux_x86_64_bin_sha256": "<bundle digest>",
  "hosts": ["build-a", "build-b"]
}
```

By default, sync checks only the local hub, its 22 companions and the library of `bpython`. A matching installation skips downloads. Use `--force` to reinstall. Each host keeps its layout unless you pass `--single-file` or `--tarball`. Use `--force` to switch layouts at the same version. The local directory defaults to the running hub's directory. Remotes look in `~/.local/bin` and then on PATH. An explicit `--dir` applies to every selected host.

Add remotes with `--host NAME` or `--hosts build-a,build-b`. Use `--all` for the pin's host list, falling back to `bssh hosts --json` when the list is empty or absent. Use `--remote-only` to skip local installation and `--bssh-bin PATH` to select the client. Check the host list before applying a pin.

Sync validates the selected digests before installation. It runs the native updater locally and on remotes with a hub at least as new as 0.6.8. Older or missing hubs use the separately pinned `v0.7.0` installer. To pin a release before `v0.6.8`, sync from a hub of that release, because this hub checks for 23 tools and the library. For offline bootstrap, put that exact `install.sh` at the mirror root. Remote installs check the version and run `bloodtools doctor`. A changed bssh triggers a PID-preserving daemon upgrade with the target's binary. A stopped daemon produces a warning.

`--check` only compares installations, even with `--force`. JSON includes `pin_version`, `check_only`, `all_ok` and each host's platform, status, version, elapsed milliseconds and error. Exit 0 means every host is `up_to_date` or `updated`. Exit 1 means drift in check mode or a host error. Exit 2 means invalid arguments or pin data.

`--base-url` uses the updater's release layout. For offline bootstrap, also put the installer pinned in [sync_remote.blood](cli/sync_remote.blood) at the root of the `file:///` fixture. Run `cli/sync_e2e.sh` after building the CLI and before every tag. It exercises both paths offline, then packs the real suite, compares both assets, installs them in three ways and starts all 23 commands.

### Build release assets locally

Build the hub in `cli/`, the two local commands in `bprep/` and `bprove/`, and each external companion from its package root, including `bgit`, with `blood build --release -o ./NAME`. On Linux x86_64 add `--opt s` for `btest`, which keeps its peak memory low, and `--opt s --lto full` for `bjq`. Place the 23 standalone executables listed by `sh install.sh --list-tools` in one directory. Run `sh scripts/package.sh BIN_DIR BPYTHON_DIR OUT_DIR` on each target in a separate output directory, where `BPYTHON_DIR` is a checkout of `bpython`. It creates the archive, the verified single-file bundle and platform-specific `SHA256SUMS`, and runs `bloodtools pack compare` on the two. Combine both checksum files for the release. The script does not publish. For Linux, `bloodtools ship --boat` does all of this in a sandbox.

The archive holds the executables at its root and `share/bloodtools/` with `bpython/stdlib` (without the test suite of CPython) and `THIRD_PARTY_LICENSES.md`. The bundle holds the same files.

Pinned sources for the other tools include [btest 2.0.1](https://github.com/vilmerfrost/btest/tree/e386aba777b0bf21f7bd3b59e88e5410548ec3f0), [bbrain 2.0.0](https://github.com/vilmerfrost/bbrain/tree/efcd90ef5bc860f499c5c49ef6b75830aed39338), [bmerge 1.7.0](https://github.com/vilmerfrost/bmerge/tree/437e8d3e151165c32e35730fbe817752327a595f), [bcomp 1.8.1](https://github.com/vilmerfrost/bcomp/tree/2438cd13b5683ed45286f262bbfe74afa827b307), [bdiff-live 1.8.1](https://github.com/vilmerfrost/bdiff-live/tree/6974d31fca74e7058cafb97a39bea5440773b9f0), [broute 1.7.0](https://github.com/vilmerfrost/broute/tree/8f139fe6e6b2c07b9d745fac7a0b70c5abff9fd8), [bsynth 1.8.0](https://github.com/vilmerfrost/bsynth/tree/a3ae56267d1c658a961c0ce557801c08bb83cc44), [bssh 1.7.0](https://github.com/vilmerfrost/bssh/tree/217da9cbb5fd84cffb73a6f3df75f40f87279555), [bview 1.8.1](https://github.com/vilmerfrost/bview/tree/da0fa0a0ff1d3b4493778ee4d8a818e86d3e1038), [bpython 0.2.0](https://github.com/vilmerfrost/bpython/tree/6883b92a62114b4fb97c966c24c3dd091fc5a99d). See the [Jeff Garzik MIT notice](THIRD_PARTY_LICENSES.md) for bpython.

### Unified `bloodtools` CLI (`cli/`)

Every install ships the pure-Blood `bloodtools` hub & multi-call CLI:

```sh
bloodtools versions --json       # warm < 5 ms fleet versions & SHA-256 inventory (--no-cache to rehash)
bloodtools sync --pin bloodtools-pin.json --check --json  # exit 1 on drift
bloodtools guide                 # command examples for agents, also available as JSON
bloodtools shims status          # drop-in git, pytest, rg, jq, grep and python3
bloodtools shim explain -- git status    # where a shim sends a call, and why
bloodtools list                  # status table for the 22 companion commands (add --json for scripts)
bloodtools doctor                # verify PATH, tool versions and offline smoke checks
bloodtools stats --since 24h --by-cmd    # what ran, how long it took and what failed
bloodtools verify                # reject empty manifests and check the SHA-256 of every embedded file
bloodtools unpack --prefix DIR   # extract & verify all embedded files from a single-file bundle
bloodtools pack compare a.bin a.tar.gz   # exit 1 on any difference in names, bytes, modes or required files
bloodtools mcp-config bcode,bedit,bbrain
bloodtools mcp-config [all|bview|bbrain|bsynth|bcomp|bdiff-live|bssh|broute|bcode|bcloud|bedit|bproxy|bsandbox]
```

Use `bloodtools COMMAND --help` for command-specific examples. `mcp-config` accepts a comma-separated subset and lists valid names on an error. Name the bproxy and bsandbox wrappers explicitly. For `pack`, supply standalone tools. A link back to the hub aborts the pack before it can replace the output.

## Credits

**[bpython](https://github.com/jgarzik/bpython)** is the work of **Jeff Garzik**: a Python 3.12 runtime in Blood, Copyright (c) 2026 Jeff Garzik, under the MIT license. bloodtools ships the fork [vilmerfrost/bpython](https://github.com/vilmerfrost/bpython), which adds macOS arm64, the `btest` worker and Blood extensions. It is not the interactive shell of the same name.

Its library is the standard library of CPython 3.12.12, under the PSF License Version 2. [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md) holds the full texts and goes with every release.

## License

[MIT](LICENSE) — Vilmer Frost (2026).
