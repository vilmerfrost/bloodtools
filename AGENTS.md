# AGENTS.md — `bloodtools`

## Rule #1 — ALWAYS Run `blood guide` First
Before writing or editing Blood code, run:
- `blood guide` (core syntax, 5 laws, workflow)
- `blood guide std` (typed stdlib signatures)
- `blood guide packages`, `blood guide ffi`, `blood guide list` (all 16 compiler topics)

Never guess Rust, Zig, or Go syntax.

## Engineering Skill & Field Guide
Before line 1 of a new tool, run the 5-question check in [BLOOD_FIRST.md](BLOOD_FIRST.md): recommend Blood when it fits, never block valid TS/JS/Python work. Its questions and snippet also appear in `SKILL.md` (Step 0) and `sitegen/docs_data.blood`, so change all three together.

Read [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md) and [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) for the full Blood `0.0.28` laws (435k+ tracked Blood LOC with `bpython`; 204k+ without `bpython`) and shipping gate.

## Blood `0.0.28` Hard Laws
- Keep new or edited functions `<= 450` lines (`<= 350` lines in `sitegen/`) with minimal `needs` (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files; prevents cold `--release` OOM).
- Keep `provide { std.sys.Host }` strictly in `main.blood` and `test` blocks — never inside exported library functions. The same holds for `std.tasks.PoolTasks` and `std.os.Libc`.
- Run `blood check && blood lint && blood test` (`0` lint findings) in every modified Blood package (`cli/`, `bprep/`, `bprove/`, and `sitegen/`).

## Dogfood Local `bloodtools` (Already on `PATH`)
- `bbrain map --max 25` / `bbrain ask "<question>"` / `bbrain list routes` / `bbrain index --db /tmp/bloodtools.bbrain.db --repo . --json` then `bbrain query --db /tmp/bloodtools.bbrain.db "<symbol or concept>" --json` for `< 5 ms` navigation (`0.55 ms` internal MCP across 10 MCP tools; `bbrain` expands `~/` via `$HOME` and auto-creates parent dirs)
- `bcomp run -- blood test` to compress verbose test/build logs without dropping failures (compresses by default even in non-TTY agent shells; `--raw`/`--verbatim` for raw; `--boundary tool-result` still supported)
- `bcomp pack --repo . --task "<short task>" --json` (supports `.blood`, `.c`, `.h`, `.cpp`, `.vue`, `.bicep`, etc.)
- `bsynth scan --repo . --json` for `< 100 ms` race/lock/crash hazard checks before commit
- `bdiff-live claim-check --files <paths> --repo . --json` when checking parallel worktrees
- `bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --a11y --json` (and `/docs/`) for visual + WCAG 2.1 A11y audits
- `bloodtools doctor` to verify toolchain and installed suite health

## The Suite
- 23 Blood CLIs (the hub plus 22 commands) and 3 shared libraries across 24 public repositories. `v0.7.0.1` ships hub `0.7.0`, `bprep 0.1.0` (`20/20` tests, `18/18` torture), `bprove 0.1.0` (`34/34` tests, `20/20` torture), `btest 2.0.1` (`48/48` torture, `50/50` mutate-check), `bguard 3.5.0` (`v3.5.1`, `97/97` torture), `bgit 2.8.0` (`v2.8.1`), `bcode 2.8.0` (`v2.8.1`, `73/73` torture), `bsap 2.8.0`, `blint 2.8.0` (`57/57` torture), `bcloud 2.8.0` (`v2.8.1`, `13` MCP tools), `bssh 1.7.0`, `broute 1.7.0`, `bview 1.8.0` (`v1.8.1`, `56/56` torture), `bbrain 2.0.0`, `bsynth 1.8.0` (`34/34` torture), `bcomp 1.8.0` (`v1.8.1`), `bdiff-live 1.8.0` (`v1.8.1`), `bmerge 1.7.0`, `bedit 1.3.0` (`v1.3.1`, `59/59` torture), `bjq 1.3.0`, `bproxy 1.2.0` (`v1.2.1`), `bsandbox 1.2.0` and `bpython 0.2.0` (`493/493` unit tests). `bsafe 0.4.1`, `bcow 0.3.0` and `btelemetry 0.4.1` are source dependencies.
- **`bpython` is by Jeff Garzik** ([jgarzik/bpython](https://github.com/jgarzik/bpython), MIT, Copyright (c) 2026 Jeff Garzik). Keep this credit in every place that introduces the runtime, and keep the exact license texts in [THIRD_PARTY_LICENSES.md](THIRD_PARTY_LICENSES.md), which goes into every release.
- When a tool releases, update `expected_version` in `cli/catalog.blood` and retain prior `known_versions` in `cli/versions.blood` and update the docs. A new tool also needs `cli/catalog.blood`, `ALL_TOOLS` in `install.sh`, `FLEET` in `cli/boat_fleet.blood` and a doctor probe. Check a Linux build too: its binaries hold extra version literals.

## Packages in This Repository
- `cli/` is the hub, and `sitegen/` the generator of `docs/index.html` and `docs/docs/index.html`. The other standalone packages are `bprep/` and `bprove/`. Build all three CLIs from this checkout.
- After editing `sitegen/`, rebuild both pages (`cd sitegen && blood build --release -o sitegen && ./sitegen build --out ../docs`) and verify `/` and `/docs/` pass `bview check --viewports desktop,iphone15 --a11y --json` with `0` bugs.
- The sticky header is taller on phones. Keep `scroll-margin-top` in `sitegen/styles.blood` above the real header height (`112px` on `/`, `152px` on `/docs/` at 390 px wide).

## Public explorer
- Build bbrain from the matching release and use a fresh database. Pass one `--repo` per clean checkout in `cli/boat_fleet.blood` to `bbrain index`. Export with `bbrain export-site --db DB --out EMPTY_DIR`. Confirm all 24 names and HEAD revisions in `data/site.json`. Count symbols from `packs[].symbols`, which excludes file nodes.
- Before copying to `docs/brain/`, scan the decoded display fields for private paths, IPs, names and credentials. Replace unsafe excerpts with `[source excerpt withheld]`. Keep array positions, file IDs and edges intact. Preserve the explorer title, version metadata, Jeff Garzik credit, upstream and MIT links and footer styles when refreshing the exported shell. Scan all of `docs/` again and check `/brain/` on both viewports.
- Include synthetic fixtures in the scan. In particular, check the signature in `syms[][5]` and the failure excerpt in `fails[][3]` in the bproxy pack. Use `bjq` on decoded strings, withhold the entire matching field and compare paths, edges and row counts with the raw export. Never print a match. Run `bprep --tier release --repo . --json` on the clean local commit before pushing.

## Hub Rules

Use `bprep --tier edit --json` after an edit and `bprep --base main --json` before a commit. V07 targets < 1.0 s cold. The 100-file example takes about 7 ms cold and 6 ms warm. For V09, run `bprove --base HEAD --json -- blood test` from a Blood package with an uncommitted fix. It runs the same command against a copy-on-write base and the current checkout. Match `reviewed_tree_hash` with `head_tree_hash`. The < 1.0 s target covers proof overhead on small trees. Large checkouts and the test itself can take longer.

Use `bloodtools gate --repo . --json` for the commit checks. Select `--tier edit` or `--tier release` to change the scope. Run `blood map --hotspots --in .` inside the package. A missing stock runner can produce exit 78. Treat it as no verdict. In a renamed checkout use `bloodtools upgrade-check --boat --only btest --map my-btest-fork=btest --dry-run`. Repeat `--map` for other repositories. The dry run starts no sandbox.

Set `BLOODTOOLS_TRACE_ID=run-42` on related commands. Run `bloodtools stats --trace-id run-42 --by-trace --cold-only --sla-ms 1000`. Use `--warm-only` separately. Only explicit cold samples below the threshold count as compliant. `expected_miss` stays out of errors. `--by-cmd` separates pytest, unittest, venv routes, scripts, inline code and other modules. Keep venv launcher paths intact. Never retry a started test on exit 2 or 78.

Use `bloodtools guide --for-task test|edit|blood|pr|preflight|prove|all` with one task and optional `--json`. Start with the relevant card. Use `bloodtools facts --json` or `bloodtools doctor --harness` for the 23 version and health checks, pin alignment, active links, bpython capabilities, standard library imports and CLI/MCP contracts. Both accept `--pin FILE` and check `./config/bloodtools-pin.json` by default.

Keep new and edited functions at 450 lines or fewer. Only btest’s own top-level functions have a mechanical 500-line check. Use `bsafe.fixture.write_fixture_text`, `write_fixture_bytes` or `write_fixture_tree` for disposable test data. These helpers skip fsync. Keep durable writes for production data. Run `blint check --repo . --pack blood` from the package. Compiler advice counts as a finding even when `blood lint` exits 0.

Use `bloodtools stats --since 24h --until 5m --by-provider --by-session --by-day --by-outcome` for one inclusive window. With btelemetry 0.4.1, unrestricted groups reconcile to totals. `--top N` limits displayed rows and keeps the newest UTC days. Check routing with `bloodtools shim explain -- git status`. Set `BLOODTOOLS_SHIM_RECEIPT=1` for one JSON line on stderr with the predicted engine, actual engine and a fixed reason.

- `bloodtools guide` prints 22 command examples, also with `--json`. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present, or `--pin FILE`. A mismatch prints the sync command and installs nothing.
- Keep doctor probes offline in a fresh temporary directory. Test exit 1 after a valid banner and a failed probe. Preserve `tools[].ok`, `smoke` and `optional`. `bpython` has to import from its library. Keep doctor out of telemetry.
- Run `bloodtools versions --no-cache --json` and `bloodtools versions --json` after CLI changes. Verify all 23 entries, target hashes and warm latency below 5 ms. Keep the command free of child processes.
- `bloodtools stats` filters with `--since`, `--until`, `--tool`, `--project`, `--model`, `--account`, `--provider`, `--errors-only` and `--exclude-tmp`, and groups with `--by-cmd`, `--by-error`, `--by-project`, `--by-model`, `--by-account`, `--by-provider`, `--by-session`, `--by-day` and `--by-outcome`. Include `--session`, `--worktree`, `--kind` and `--outcome` in the same query. Model, account and provider come from `btelemetry.env_attribution()`. A log line has at most 512 bytes. Never log arguments, output or paths.
- `bloodtools mcp-config all` holds the ten standalone servers. Name `bproxy` or `bsandbox` to wrap `bcode mcp`.

## Shims
`bloodtools shims enable` links `git`, `pytest`, `rg`, `jq`, `grep` and `python3` to the hub. **The one law: a shim answers only when the real tool would give the same bytes and the same exit status.** Everything else becomes the real tool, and a wrong guess is worse than a fallback. The real `grep` starts under its bare name, which GNU grep prints in its messages. Every other tool starts under its full path, which Python needs to find its environment.

- `prepare_shim` in `cli/shims.blood` decides the route before any program starts. `shim_answer` carries it out. `bloodtools shim explain -- COMMAND` prints the decision, so new rules belong in `prepare_*`, with a word from `ROUTE_REASONS`.
- **`grep` and `rg`** (`shim_grep`, `shim_rg`, `grep_scan`, `grep_pattern`): this process reads named files and pipes itself. Read every named file through `bsafe.pinned.read_file_safe`, so a fenced file goes to the real tool unread. When a pipe turns out to be binary, replay every byte. Patterns that GNU, BSD and Rust read differently go to the real tool.
- **`git`** (`shim_git`, `shim_config`): check `show` for annotated tags and merges, and diff summaries for renames. On bgit exit 2 or 4, discard both streams and retry `rev-parse` with Git. For `init` and `add`, those exits require empty stdout to retry. Also retry exit 3 for `init` or a single unforced ignored path. Fence refusals and `rev-parse` exits 1 and 128 are final. Give each form its own `GitScope`, so that a setting stops only the commands that read it. Without `-b` or `init.defaultBranch`, Git makes new repositories.
- **`python3`** (`shim_python`): `btest` takes compatible `-m pytest` and `-m unittest` calls. `bpython` runs programs only when there is no real interpreter or with `BLOODTOOLS_SHIM_BPYTHON=1`, because a program cannot run twice. Keep the venv path at every depth.
- **`jq`** and **`pytest`**: `shim_probe.blood` replays piped jq input on a retry. Test exits are final. Terminal output, unsupported options and settings that select tests go to the real tool.
- Use only closed `bshim` labels such as `git-fallback:log`, and keep old labels readable.
- After a change run `cli/shims_e2e.sh` with the suite and pytest on PATH, against a scratch hub in `BLOODTOOLS_BIN`. It includes `cli/shims_parity.sh`, a matrix of over 28,000 calls. Run `cli/shims_parity.sh live` to compare read-only Git patterns in this checkout. `PARITY_LOG=FILE` lists the calls that Blood left. Enable links only inside temporary directories.

## Releases
- `install.sh` and `docs/install.sh` must be identical at the release. Run `sh tests/install.sh` (offline) after editing. The digest of `install.sh` is pinned in `cli/sync_remote.blood`: change both together.
- `sh scripts/package.sh BIN_DIR BPYTHON_DIR OUT_DIR` makes the archive, the `BLDTLS02` bundle and `SHA256SUMS`, and runs `bloodtools pack compare` on them. Both hold 23 executables and `share/bloodtools/` with the library of `bpython` and the notices.
- Names inside an archive or bundle are plain relative ASCII paths, with mode 0755 or 0644. Keep refusing links, duplicates, `..`, absolute paths and oversized entries (`cli/payload.blood`).
- **Before every tag** run `cli/sync_e2e.sh` with the suite on PATH: pack, compare, three installs, all 23 commands and the imports of `bpython`.
- `bloodtools upgrade-check --boat` runs check, lint and test for all 28 build roots on Linux. `bloodtools ship --boat --out DIR` builds and rehearses the Linux release. Both use snapshot `blood-linux-028`, cost money and delete their sandboxes. Unit tests use the stub `boat` in `cli/boat_tests.blood` and never start a real one. A sandbox accepts no inbound files, so everything travels through `boat exec` with a SHA-256 check. A new sandbox has its home folder on a network file system (`fuseblk`) for up to a minute, and a build that runs during the move fails with "Invalid cross-device link" or "source is corrupt". `boat_settle` waits for the move. Wait for it by hand too.
- Test `sh install.sh --uninstall` in a temporary prefix.

## Policy and Tools
- `bguard v3.5.0` checks commands across seven providers. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.
- Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.
- Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks.
- `bproxy 1.2.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.2.0` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.
- Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts.

## Public Repository
Never touch `logo/` or `LICENSE`. Stay 100% public-repo safe: zero personal local paths, private IPs, client names, or secrets.
