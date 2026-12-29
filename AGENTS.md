# AGENTS.md — `bloodtools`

## Rule #1 — ALWAYS Run `blood guide` First
Before writing or editing Blood code, run:
- `blood guide` (core syntax, 5 laws, workflow)
- `blood guide std` (typed stdlib signatures)
- `blood guide packages`, `blood guide ffi`, `blood guide list` (all 16 compiler topics)

Never guess Rust, Zig, or Go syntax.

## Engineering Skill & Field Guide
Before line 1 of a new tool, run the 5-question check in [BLOOD_FIRST.md](BLOOD_FIRST.md): recommend Blood when it fits, never block valid TS/JS/Python work. Its questions and snippet also appear in `SKILL.md` (Step 0) and `sitegen/docs_data.blood`, so change all three together.

Read [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md) and [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) for the full Blood `0.0.26` laws (435k+ tracked Blood LOC with `bpython`; 204k+ without `bpython`) and shipping gate.

## Blood `0.0.26` Hard Laws
- Keep new or edited functions `<= 450` lines (`<= 350` lines in `sitegen/`) with minimal `needs` (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files; prevents cold `--release` OOM).
- Keep `provide { std.sys.Host }` strictly in `main.blood` and `test` blocks — never inside exported library functions.
- Run `blood check && blood lint && blood test` (`0` lint findings) in every modified Blood package (`cli/` and `sitegen/`).

## Dogfood Local `bloodtools` (Already on `PATH`)
- `bbrain index --db /tmp/bloodtools.bbrain.db --repo . --json` then `bbrain query --db /tmp/bloodtools.bbrain.db "<symbol or concept>" --json` for `< 5 ms` navigation (`bbrain` expands `~/` via `$HOME` and auto-creates parent dirs)
- `bcomp run -- blood test` to compress verbose test/build logs without dropping failures (compresses by default even in non-TTY agent shells; `--raw`/`--verbatim` for raw; `--boundary tool-result` still supported)
- `bcomp pack --repo . --task "<short task>" --json` (supports `.blood`, `.c`, `.h`, `.cpp`, `.vue`, `.bicep`, etc.)
- `bsynth scan --repo . --json` for `< 100 ms` race/lock/crash hazard checks before commit
- `bdiff-live claim-check --files <paths> --repo . --json` when checking parallel worktrees
- `bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --a11y --json` (and `/docs/`) for visual + WCAG 2.1 A11y audits
- `bloodtools doctor` to verify toolchain and installed suite health

## Repo-Specific Notes (`bloodtools`)
- The suite includes 20 Blood CLIs (the hub plus 19 commands) and 3 shared libraries across 23 public repositories. `v0.6.6` ships `btest 1.5.6`, `bguard 3.2.4`, `bgit 2.5.3`, `bcode 2.5.3`, `bsap 2.5.2`, `blint 2.5.1`, `bcloud 2.5.1`, `bssh 1.5.1`, `broute 1.5.2`, `bview 1.5.1`, `bbrain 1.6.3`, `bsynth 1.5.1`, `bdiff-live 1.5.1`, `bedit 1.0.1`, `bjq 1.0.0`, `bproxy 1.0.0` and `bsandbox 1.0.1`. `bcomp` and `bmerge` stay at `1.5.0`. `bsafe`, `bcow` and `btelemetry` are `v0.1.0` source dependencies. Run `bloodtools stats --by-project` for local usage. The release total is `552/552` torture checks. `bpython` stays optional.
- Use `bloodtools guide` in any directory for 20 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
- Keep doctor probes offline in a fresh temporary directory. Test exit 1 after a valid banner and a failed probe. Preserve `tools[].ok`, `smoke` and `optional`. Skip absent `bpython` and check `import json` when present. Keep doctor out of telemetry. Verify logged `bpython` calls in the stats table and JSON `by_tool`, including rotated logs and `-c` or `-m` labels.
- `bloodtools shims enable` links `git`, `pytest`, `rg`, `jq`, `grep` and `python3` to the hub. Keep the flag checks in `cli/shims.blood`, `shim_git.blood`, `shim_rg.blood` and `shim_jq.blood` conservative. `btest 1.5.2` and later accept `-k EXPR`, `-x` and `--exitfirst`. Preserve config checks and retry rejected options with pytest. Test with `bjq 1.0.1`, including `--raw-output0` and `-n` input replay. Keep terminal output, unsupported options and non-JSON formats with jq. `shim_probe.blood` buffers results and replays piped JSON on retry.
- Use `bgit 2.5.4` for `git init`, `rev-parse` and noninteractive `add`, also with `-C DIR` and `--no-optional-locks`. Check matching Git includes through four levels. Compare status, names, small stats, two-revision merge bases and current branches with Git. Leave log abbreviations and complex stats to Git. Keep overrides, interactive staging and fresh init that may print branch advice with Git. Retry empty stdout on exits 2 and 4. Retry exit 3 for init or a single unforced ignored path. Keep fence refusals and rev-parse exits 1 and 128 final. Check repeated `-C`, `--git-path`, `HEAD:file` and `@{u}`. `BLOODTOOLS_SHIM_GIT=0` bypasses bgit. For E2E, set `BLOODTOOLS_BIN` to an absolute scratch hub path or build `cli/bloodtools`.
- Use only closed `bshim` labels such as `git-fallback:log`. Keep old labels readable and check `stats --json` for `top_fallbacks`. Never include arguments or paths. Build the hub and run `sh cli/shims_e2e.sh` with Python and pytest. Enable links only inside the temporary directory.
- `shim_grep.blood` uses `bcode` for one literal text file. `shim_python.blood` uses `btest` only for compatible `-m pytest` and `-m unittest` calls. Keep the venv path even at depth 2. Bypass with `BLOODTOOLS_SHIM_GREP=0`, `BLOODTOOLS_SHIM_PYTHON=0`, the engine switches or `BLOODTOOLS_SHIMS_OFF=1`.
- `bproxy 1.0.0` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.0.1` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

- `bguard v3.2.4` passed `98/98` tests and `68/68` torture checks. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.
- Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.
- Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks. `btest` caught `50/50` mutations.
- `bssh` adds Paste to the first mobile keybar and `--background` to macOS service installs. `bcomp` redacts tokens even in short, non-verbatim output. `blint review --diff -` reads stdin. `btest --version` prints the release version. Subcommand help exits 0 in `bguard`, `blint` and `btest`.
- Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts. `bguard 3.2.4` runs hooks directly with `bguard hook --provider claude --policy-dir DIR`. `broute 1.5.2` collects `quota --live` and returns compact picks (682 B in the warm benchmark). `btest` detects `.venv`, simulates pgvector and row-level security (RLS), and runs native `psycopg` over TCP.
- Use `sh install.sh --list-tools` for the release roster. Run `sh scripts/package.sh BIN_DIR OUT_DIR` on each target to build local assets. Test `--uninstall` in a temporary prefix.
- Run `bloodtools versions --no-cache --json` and `bloodtools versions --json` after CLI changes. When a tool releases, add its version to `known_versions` in `cli/versions.blood` and check a Linux build too: its binaries hold extra version literals. Verify all 21 entries including optional `bpython`, target hashes and warm latency below 5 ms. Keep the command free of child processes. Use `doctor` to test actual execution and Python imports.
- Contains two standalone Blood packages: `cli/` (`bloodtools` multi-call hub) and `sitegen/` (pure-Blood static site generator for `docs/index.html` and `docs/docs/index.html`).
- After editing `sitegen/`, rebuild both pages (`cd sitegen && blood build --release -o sitegen && ./sitegen build --out ../docs`) and verify `/` and `/docs/` pass `bview check --viewports desktop,iphone15 --a11y --json` with `0` bugs.
- `install.sh` and `docs/install.sh` must stay identical. Run `sh tests/install.sh` (offline) after editing them. `bpython` needs `stdlib/` beside its binary: keep the `import json` check in the installer and in `bloodtools doctor`, and keep `bpython` out of `bloodtools pack`.
- The sticky header is taller on phones. Keep `scroll-margin-top` in `sitegen/styles.blood` above the real header height (`112px` on `/`, `152px` on `/docs/` at 390 px wide).
- Never touch `logo/` or `LICENSE`. Stay 100% public-repo safe: zero personal local paths, private IPs, client names, or secrets.
