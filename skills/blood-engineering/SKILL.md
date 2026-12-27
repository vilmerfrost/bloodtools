---
name: blood-engineering
description: Build, optimize, test, and ship production Blood 0.0.25 systems tools and libraries using hard-won lessons from 209k+ LOC across 10 native tools. Always starts with `blood guide`.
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
blood show <symbol>   # exact per-function signature & docs from installed std/packages
blood map --sig       # module & function signature map (also spots oversized functions)
```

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
| `push(&mut v, item)` | `push(mut v, move item)` | Explicit `mut` / `move` at call sites; no `&mut` |
| `if let Some(v) = x` / `std::fs` | `if x is .Some(v)` / `std.sys.Fs` | Dot paths & `is` pattern tests |
| `xs.len` | `xs.len()` | Length is always a method call |
| `provide { std.sys.Host }` in lib fn | Declare `needs { std.sys.Fs }`, provide in `main` | Libraries cannot provide host layers |
| `lstat` on symlinked tool binary | `stat_follow_os` | Follows `~/.local/bin` & multi-call symlinks |
| 900-line dispatcher + wide `needs` | Split into `<= 450`-line helpers + narrow `needs` | Prevents `41.7 GiB` cold-build OOM (`-> 2.90 GiB`) |
| Write `> 64 KB` to child stdin at once | Chunk stdin `<= 32 KB` or interleave read/write | Avoids macOS `64 KB` pipe deadlock |

---

## Hard-Won Blood `0.0.25` Engineering Laws (209k+ LOC Across 10 Production Tools)

### 1. Compiler OOM Guard (`<= 450` Lines & Minimal `needs`)
- **Keep every function `<= 450` lines** (hard ceiling `500` lines, enforced mechanically in torture tests) and **trim unused `needs { ... }` effect rows**.
- Giant `800+` line dispatchers/handlers with wide effect sets cause Blood `0.0.25` cold `--release` builds to spike past **`40 GiB` RSS** (`41.7 GiB` observed in production).
- Splitting monolithic dispatchers into focused sub-functions with narrow `needs` drops cold release builds to **`< 3 GiB` RSS (`2.90 GiB`) and `< 30 s`**.
- Check hotspots and signatures regularly with `blood map --sig`.

### 2. Capability & `provide` Boundary Law
- **Library packages must NEVER `provide { std.sys.Host }` or `PoolTasks` inside exported functions.**
- Keep `provide { std.sys.Host }` strictly at the binary entrypoint (`main.blood`) and inside unit `test` blocks.
- Declare minimal `caps` / `grants` in `package.blood` (`Dep { name, source, caps }` and root `Grant { via, caps }`) so every package's authority is explicit and auditable.

### 3. Systems, FFI & Cross-OS Gotchas (macOS `arm64` + Linux `x86_64`)
- **Symlinked binaries:** Use `stat_follow_os` (never `lstat`) when inspecting or resolving symlinked executables, multi-call dispatchers, or installed shims.
- **macOS `64 KB` pipe deadlock:** On Darwin, pipes buffer `64 KB`. Writing large batches synchronously to a child's `stdin` (such as `git cat-file --batch`) before draining `stdout` deadlocks. Always chunk `stdin` writes to **`<= 32 KB`** or interleave non-blocking/threaded reads and writes.
- **Target-scoped FFI link blocks:** Split Darwin (`macos: Link`) and Linux (`linux: Link`) libraries cleanly in `package.blood` (`Ffi { symbols, common: Link, macos: Link, linux: Link }`) — e.g. `ncurses`/`panel` + Homebrew `-I`/`-L`/`-Wl,-rpath` on macOS vs `ncursesw`/`panelw`/`tinfo` on Linux. Guard OS-specific C shims with `#ifdef __APPLE__`.
- **Non-login remote shells:** Remote `ssh` / `bssh` invocations often inherit a bare `PATH`. Wrap remote commands as `sh -c 'export PATH="$HOME/.local/bin:/opt/homebrew/bin:$PATH"; ...'` so `blood` and `bloodtools` resolve reliably.

### 4. Agent-First Tool Design
- **Machine-readable & low-token by default:** Support `--json` for structured consumers and `--compact` (or compact default receipts) for failure/summary output so AI agents do not drown in 40k-token dumps.
- **Clean exit codes & escape hatches:** Return distinct, documented exit codes (`0` pass, `1` failure, `2` usage error, `78` kill-switch bypass via `B*_OFF=1`).
- **Zero orphaned processes:** Every daemon or subprocess manager (Chrome, PTYs, workers) must clean up on exit and expose `doctor --cleanup` / `down` to reap stragglers.
- **Self-contained HTML reports (`< 950 KB`):** Embed compressed WebP data URIs inline rather than relative local image paths (sandboxed viewers enforce a `1 MB` ceiling and block relative file paths), and set `flex-shrink: 0` on zoomed/lightbox images so high-DPI screenshots never squash.

### 5. Dogfooding Loop — All 10 `bloodtools` Binaries (On `PATH`)
Actively use the installed native `bloodtools` binaries while developing Blood & polyglot repos:
- **`bbrain`** — `< 5 ms` offline symbol & commit radar (use before grepping big repos):
  ```sh
  bbrain index --db /tmp/repo.bbrain.db --repo . --json
  bbrain query --db /tmp/repo.bbrain.db "<symbol or concept>" --json
  ```
- **`bcomp`** — `57 µs` output compressor & minimal task context packer (zero dropped errors):
  ```sh
  bcomp run -- blood test
  bcomp pack --repo . --task "<short task>" --json
  ```
- **`btest`** — zero-subprocess Python, `pytest`, Postgres Wire v3 (`--pg-pool`), Blood package (`--blood-pkg`), AOT, `--chaos`, and `--compact` runner:
  ```sh
  btest pytest tests/ --pg-pool --jobs 8 --compact
  btest --blood-pkg .
  ```
- **`bsynth`** — `< 100 ms` static + chaos prover for race, lock, TOCTOU, and crash hazards:
  ```sh
  bsynth scan --repo . --json
  ```
- **`bdiff-live`** — `0.12 ms` real-time collision check across parallel worktrees:
  ```sh
  bdiff-live claim-check --files src/foo.blood --repo . --json
  ```
- **`bmerge`** — `47 ms` speculative batch merge-train & parallel `O(log N)` poison-branch bisect:
  ```sh
  bmerge plan --repo . --base main --branches b1,b2 --gate-cmd "blood test" --jobs 4 --json
  ```
- **`bview`** — invisible headless Chrome visual + WCAG 2.1 A11y + slow-API + load-test QA:
  ```sh
  bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --a11y --json
  bview doctor --cleanup --json
  ```
- **`bssh`** — `39 µs` encrypted remote exec & cross-platform Linux `x86_64` verification (always wrap non-login `PATH`):
  ```sh
  bssh exec <host> -- sh -c 'export PATH="$HOME/.local/bin:$PATH"; blood check && blood test'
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
3. **Unit tests:** `blood test` (or `bcomp run -- blood test`)
4. **Adversarial torture suite:** run the repo's `<tool> torture-check --all` (plus mechanical `max_fn <= 500` line check where applicable)
5. **Real-repo / workload stress test:** verify latency, correctness, and zero leaked processes on real targets
6. **Cold release build check:** time `blood build --release` and confirm peak RSS (`< 3 GiB`) and build wall time (`< 30 s`)
7. **Public-repo zero-PII hygiene check:** confirm zero personal local paths (`/Users/...`, `/home/...`), zero private IPs, zero private client names, zero tokens/keys, and never modify `logo/` or `LICENSE`.
