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
- `v0.5.7` includes 16 Pure-Blood CLIs (the hub plus 15 commands) and 2 shared libraries across 18 public repositories. `bgit`, `bsap`, `bcode`, `blint` and `bcloud` report `2.0.0`. `bsafe` and `bcow` are `v0.1.0` source dependencies. The release total is `293/293` torture checks. `bpython` stays optional.
- `bguard v3.0.0` passed `65/65` tests and `44/44` torture checks. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.
- Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.
- Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks. `btest` caught `50/50` mutations.
- `bssh` adds Paste to the first mobile keybar and `--background` to macOS service installs. `bcomp` redacts tokens even in short, non-verbatim output. `blint review --diff -` reads stdin. `btest --version` prints the release and stage. Subcommand help exits 0 in `bguard`, `blint` and `btest`.
- Use `bloodtools sync --pin FILE` to check and install a pinned release across hosts. `bguard 3.0.0` runs hooks directly with `bguard hook --provider claude --policy-dir DIR`. `broute 1.3.0` collects `quota --live` and returns compact picks (682 B in the warm benchmark). `btest` detects `.venv`, simulates pgvector and row-level security (RLS), and runs native `psycopg` over TCP.
- Use `sh install.sh --list-tools` for the release roster. Run `sh scripts/package.sh BIN_DIR OUT_DIR` on each target to build local assets. Test `--uninstall` in a temporary prefix.
- Run `bloodtools versions --no-cache --json` and `bloodtools versions --json` after CLI changes. Verify all 17 entries including optional `bpython`, target hashes and warm latency below 5 ms. Keep the command free of child processes. Use `doctor` to test actual execution and Python imports.
- Contains two standalone Blood packages: `cli/` (`bloodtools` multi-call hub) and `sitegen/` (pure-Blood static site generator for `docs/index.html` and `docs/docs/index.html`).
- After editing `sitegen/`, rebuild both pages (`cd sitegen && blood build --release -o sitegen && ./sitegen build --out ../docs`) and verify `/` and `/docs/` pass `bview check --viewports desktop,iphone15 --a11y --json` with `0` bugs.
- `install.sh` and `docs/install.sh` must stay identical. Run `sh tests/install.sh` (offline) after editing them. `bpython` needs `stdlib/` beside its binary: keep the `import json` check in the installer and in `bloodtools doctor`, and keep `bpython` out of `bloodtools pack`.
- The sticky header is taller on phones. Keep `scroll-margin-top` in `sitegen/styles.blood` above the real header height (`112px` on `/`, `152px` on `/docs/` at 390 px wide).
- Never touch `logo/` or `LICENSE`. Stay 100% public-repo safe: zero personal local paths, private IPs, client names, or secrets.
