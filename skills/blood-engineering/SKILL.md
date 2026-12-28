---
name: blood-engineering
description: Build, optimize, test, and ship production Blood 0.0.25 systems tools and libraries using hard-won lessons from 435k+ tracked Blood LOC with bpython (204k+ without bpython) across the 10-tool suite + hub. Always starts with `blood guide`.
---

# Blood Engineering Skill (Blood 0.0.25)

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

### Top 8 "Wrong -> Right" Blood `0.0.25` Traps (Fast Compiler-Error Fixes)

| Wrong (Common Guess) | Right (Blood `0.0.25`) | Why |
|---|---|---|
| `let mut x = 0` | `let x = 0` | `let` bindings are mutable by default |
| `push(&mut v, item)` | `v.push(move item)` | Method call + explicit `move`; no `&mut` |
| `if let Some(v) = x` / `std::fs` | `if x is .Some(v)` / `std.sys.Fs` | Dot paths & `is` pattern tests |
| `xs.len` | `xs.len()` | Length is always a method call |
| `provide { std.sys.Host }` in lib fn | Declare `needs { std.sys.Fs }`, provide in `main` | Libraries cannot provide host layers |
| `lstat` or `std.sys.Fs.stat` on symlinked binary | `std.sys.Fs.stat_follow_os(std.path.OsPath.from_str(bin_path))?` | Plain `std.sys.Fs.stat` also behaves like `lstat` (does not follow symlinks) |
| 900-line dispatcher + wide `needs` | Split into `<= 450`-line helpers + narrow `needs` | Prevents `41.7 GiB` cold-build OOM (`-> 2.90 GiB`) |
| Write `> 64 KB` to child stdin at once | Send `<= 32 KB`, then drain stdout before next batch | Avoids `64 KB` pipe deadlock on macOS and Linux |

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

## Hard-Won Blood `0.0.25` Engineering Laws (435k+ Tracked Blood LOC with `bpython`; 204k+ Without `bpython`)

### 1. Compiler OOM Guard (`<= 450` Lines & Minimal `needs`)
- **Keep new or edited functions `<= 450` lines with minimal `needs`** (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files) and **trim unused `needs { ... }` effect rows**.
- Giant `800+` line dispatchers/handlers with wide effect sets cause Blood `0.0.25` cold `--release` builds to spike past **`40 GiB` RSS** (`41.7 GiB` observed in production).
- Splitting monolithic dispatchers into focused sub-functions with narrow `needs` drops cold release builds to **`< 3 GiB` RSS (`2.90 GiB`) and `< 30 s`**.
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
- **Honest exit codes & exact per-tool kill switches:** `0` pass, `1` failure, `2` usage error (`bcomp`: `1`; `bbrain` DB errors exit `2`; `bmerge apply` exits `1` when refused on moved base, `2` on invalid/non-landable receipt). Kill switches vary by tool — do not assume a suite-wide exit `78`:
  - `BVIEW_OFF=1`: exits `78` (`--version` and `doctor` still run)
  - `BSSH_OFF=1`: `exec`, `up`, `run`, `ping` exit `78`; `status` and `doctor` still run
  - `BTEST_OFF=1`: `run` falls back to `python3`, `pytest` falls back to stock `pytest`, `selftests` falls back to stock `bash` (exits `78` if unavailable, never silent `0`)
  - `BSYNTH_OFF=1`: `pr-check`, `nightwatch`, MCP only (does NOT stop `scan`)
  - `BDIFF_OFF=1` (NOT `BDIFF_LIVE_OFF`): `claim-check` (empty stdout), MCP only (does NOT stop `scan`)
  - `BMERGE_OFF=1`: `apply`, `rollback` only (does NOT stop `plan`/`bisect`)
  - `BROUTE_OFF=1`: `pick`, MCP only (does NOT stop `spin-check`/`quota`)
  - `BCOMP_OFF=1`: passes through wrapped command exit code; `BBRAIN_OFF=1`: MCP only; `bpython`: no kill switch.
- **Zero orphaned processes:** Every daemon or subprocess manager (Chrome, PTYs, workers) must clean up on exit and expose `doctor --cleanup` / `down` to reap stragglers.
- **Self-contained HTML reports (`< 950 KB`):** Embed compressed WebP data URIs inline rather than relative local image paths (sandboxed viewers enforce a `1 MB` ceiling and block relative file paths), and set `flex-shrink: 0` on zoomed/lightbox images so high-DPI screenshots never squash.

### 5. Dogfooding Loop — All 10 `bloodtools` Binaries (On `PATH`)
Actively use the installed native `bloodtools` binaries while developing Blood & polyglot repos:
- **`bbrain`** — `< 5 ms` offline symbol & commit radar (use before grepping big repos; expands leading `~/` via `$HOME` natively and auto-creates parent directories):
  ```sh
  bbrain index --db /tmp/repo.bbrain.db --repo . --json
  bbrain query --db /tmp/repo.bbrain.db "<symbol or concept>" --json
  ```
- **`bcomp`** — `57 µs` output compressor & minimal task context packer (zero dropped errors; `bcomp run -- <cmd>` compresses by default even in non-TTY agent shells — use `--raw` / `--verbatim` for raw output, `--boundary tool-result` still supported; `bcomp pack` supports `.c`/`.h`/`.cpp`/`.vue`/`.bicep` alongside Blood/Python/TS/Rust/Go):
  ```sh
  bcomp run -- blood test
  bcomp pack --repo . --task "<short task>" --json
  ```
- **`btest`** — zero-subprocess Python, `pytest`, Stage 7B persistent `bpython` worker pool + pure-Blood `bpy_pg` bridge (`--pg-pool`, `--pg-tx-rollback`), Blood package (`btest run --blood-pkg`), function-level cache (`fn_hash`), AOT, `--chaos`, `--strict-blood` / `--no-fallback`, `--flake-check` / `--flake-strict` radar, and `--compact` (`-89%` to `-97%` tokens) runner (`30/30` torture):
  ```sh
  btest pytest tests/ --pg-pool --jobs 8 --compact
  btest run --blood-pkg . --flake-check
  ```
- **`bsynth`** — `< 100 ms` static + chaos prover for race, lock, TOCTOU, and crash hazards (`bsynth scan` exits `1` on any hazard including `HIGH`):
  ```sh
  bsynth scan --repo . --json
  ```
- **`bdiff-live`** — real-time collision check across parallel worktrees (`~20 ms` live with `--repo`; `0.12 ms` cached `--alerts-dir` path):
  ```sh
  bdiff-live claim-check --files src/foo.blood --repo . --json
  ```
- **`bmerge`** — `47 ms` speculative batch merge-train & parallel `O(log N)` poison-branch bisect (keep the receipt outside the checkout and pass `--sync-worktree` for a clean checked-out base):
  ```sh
  receipt=$(mktemp)
  bmerge plan --repo . --base main --branches b1,b2 --gate-cmd "blood test" --jobs 4 --receipt "$receipt" --json
  bmerge apply --repo . --receipt "$receipt" --sync-worktree --json
  ```
- **`bview`** — invisible headless Chrome visual + WCAG 2.1 A11y + slow-API + load-test QA:
  ```sh
  bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --a11y --json
  bview doctor --cleanup --json
  ```
- **`bssh`** — `39 µs` encrypted remote exec & cross-platform Linux `x86_64` verification (put `--cwd <repo>` before `--` and wrap non-login `PATH`):
  ```sh
  bssh exec <host> --cwd <repo> -- sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; blood check && blood test'
  ```
- **`broute`** — `56 µs` multi-provider live-quota routing & stuck-agent spin detector:
  ```sh
  broute pick --live-quota --task "code" --json
  broute spin-check --hours 2 --json
  ```
- **`bpython`** — free-threaded (no-GIL) pure-Blood Python 3.12 interpreter & persistent `--btest-worker` (zero CPython):
  ```sh
  bpython script.py
  bpython --btest-worker
  ```
- **`bloodtools`** — unified hub CLI (`doctor`, `list --json`, `pack` / `unpack` / `verify`, `install-links`, `mcp-config`):
  ```sh
  bloodtools doctor
  ```

### 6. Extra Blood `0.0.25` Habits That Save Hours
- **Linear resources (`linear struct`):** Always pass `move x` explicitly and consume/close on every branch (e.g. sockets, `PgConn`, file descriptors).
- **Separate pure logic from host I/O:** Keep parsing, diffing, scoring, and HTML/JSON rendering free of `needs { std.sys.Fs, std.sys.Net }` so `blood test` runs in milliseconds.
- **Zero force pushes:** On non-fast-forward remote updates, run `git pull --rebase origin main` and push cleanly.

---

## Mandatory Shipping Gate

Every change to a Blood package must clear this full pipeline before commit/push:

1. **Typecheck:** `blood check`
2. **Lint (zero findings):** `blood lint` (`0` warnings/errors)
3. **Unit tests:** `blood test` (or `bcomp run -- blood test`; compresses by default even in non-TTY agent shells, `--raw`/`--verbatim` for raw output, `--boundary tool-result` still supported)
4. **Adversarial torture suite:** run the repo's `<tool> torture-check --all` *(where available — `broute` and `bloodtools` use `blood test` + E2E checks)* (only `btest`'s torture suite checks function length mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files)
5. **Real-repo / workload stress test:** verify latency, correctness, and zero leaked processes on real targets
6. **Cold release build check:** time `blood build --release` and confirm peak RSS (`< 3 GiB`) and build wall time (`< 30 s`)
7. **Public-repo zero-PII hygiene check:** confirm zero personal local paths (`/Users/...`, `/home/...`), zero private IPs, zero private client names, zero tokens/keys, and never modify `logo/` or `LICENSE`.
