# Blood `0.0.25` Field Guide

> **Rule #1 — Start with `blood guide`, `blood show`, and `blood map` every time.**
> Before writing a single line of Blood code, run `blood guide`, `blood guide std`, `blood guide packages`, `blood guide ffi`, and `blood guide list` — plus `blood show <symbol>` and `blood map --sig` for exact per-function signatures directly from the installed compiler. Never guess Rust, Zig, or Go syntax.

This field guide distills engineering lessons from building **209,000+ lines of production Blood `0.0.25`** across **10 standalone systems tools** in the [`bloodtools`](https://bloodtools.bloodpkgs.org/) suite (`btest`, `bview`, `bssh`, `bsynth`, `bbrain`, `bcomp`, `bdiff-live`, `bmerge`, `broute`, and `bpython`), benchmarked against public multi-million-line repositories including `torvalds/linux`, `microsoft/vscode`, and `python/cpython` on both macOS `arm64` and Linux `x86_64`.

---

## 1. Always Query `blood guide` First

Blood `0.0.25` has deliberate, cohesive ergonomics that differ from Rust and Zig in small but crucial ways:

| Concept | Blood `0.0.25` | Common Guess (Wrong) |
|---|---|---|
| Mutable local | `let x = 0` (`let` is mutable by default) | `let mut x = 0` |
| Call-site mutability | `push(mut v, move item)` | `push(&mut v, item)` |
| Slice/Vec/str length | `xs.len()` | `xs.len` |
| Namespace / enum path | `std.sys.Fs` / `.Some(v)` | `std::fs` / `Option::Some(v)` |
| Pattern test | `if x is .Some(v)` | `if let Some(v) = x` |
| Effects & errors | `fn f() -> T needs { S } fails { E }` | `fn f() -> Result<T, E>` |
| Error propagation | `?`, `??`, `try { ... } catch { ... }` | `try!`, `.unwrap()` |

Make `blood guide` the very first line of every `AGENTS.md`, `CLAUDE.md`, and skill file. Humans and AI agents alike stop hitting syntax churn the moment they read `blood guide std` instead of guessing.

---

## 2. The Compiler OOM Guard: Keep Functions `<= 450` Lines & Trim `needs`

The single highest-leverage compiler lesson from scaling Blood `0.0.25` past 200k LOC:

- **Monolithic dispatchers blow up cold release RAM.** An `800+` line function carrying a wide `needs { ... }` effect row caused a cold `blood build --release` to spike to **`41.7 GiB` peak RSS** and risk OOM on laptops and CI runners.
- **Splitting fixes it dramatically.** Breaking large command dispatchers, parsers, and HTML/protocol builders into focused sub-functions of **`<= 450` lines** and trimming unused `needs` clauses cut the exact same binary's cold release build down to **`2.90 GiB` peak RSS and `< 30 s`** — a **14.4x memory reduction** with zero behavioral change.
- **Enforce it mechanically.** Add a source check in your torture suite asserting `max_fn_lines <= 500` across `*.blood` files so regressions are caught immediately, never weeks later on a release runner.

---

## 3. Capability Boundaries & the `provide` Law

Blood's algebraic effect system (`needs { ... }` / `provide { ... }`) is a superpower for testing and security — if you keep `provide` at the edge:

1. **Never `provide { std.sys.Host }` or `PoolTasks` inside library functions.** Any exported function that performs I/O should declare the narrowest capability it needs (e.g. `needs { std.sys.Fs, std.sys.Clock }`) and let the caller wire it.
2. **Keep `provide { std.sys.Host }` strictly in `main.blood` and `test` blocks.** This makes pure logic trivially testable with `MemFs` / `TempDir` and guarantees libraries cannot silently reach out to the network or spawn subprocesses.
3. **Declare minimal `caps` and `grants` in `package.blood`.** For example, when pulling an external package like `tls.io`, grant only the exact capabilities needed (`Dep { name: "tls.io", source: .Blood, caps: [.Fs, .Net] }` and `Grant { via: ["tls.io", "tls"], caps: [.Fs] }`).

---

## 4. Systems & Cross-OS Engineering (`arm64` Darwin + `x86_64` Linux)

Shipping single-file native binaries across macOS Apple Silicon (`arm64`) and Linux (`x86_64`) surfaced four subtle OS traps worth encoding in every project:

### A. Follow Symlinks with `stat_follow_os`, Never `lstat`
Multi-call binaries (`bloodtools`), Homebrew shims, and `~/.local/bin` installs rely heavily on symlinks. Checking file size, permissions, or executability with `lstat` inspects the symlink itself instead of the target binary. Always use `stat_follow_os` when resolving binaries or tool paths.

### B. macOS `64 KB` Pipe Deadlock (`git cat-file --batch`)
Linux pipes default to larger buffers, while macOS pipes fill at **`64 KB`**. If a Blood parent process writes a large batch of object hashes to a child process's `stdin` (such as `git cat-file --batch`) before reading `stdout`, both processes block forever once `stdin` and `stdout` fill simultaneously.
- **Fix:** Chunk `stdin` writes to **`<= 32 KB`** per batch or interleave reading `stdout` while feeding `stdin`.

### C. Target-Scoped FFI Link Blocks in `package.blood`
Blood `0.0.25` supports clean target-scoped `Link` blocks inside `Ffi`:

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
- **Single-file multi-call bundle (`BLDTLS01`):** For ephemeral cloud sandboxes (E2B, containers, air-gapped VPS hosts), `bloodtools pack` bundles all suite binaries into one self-verifying executable. Symlinks dispatch each tool name, extracting on first use to `${XDG_CACHE_HOME:-$HOME/.cache}/bloodtools/<sha12>/<tool>` with SHA-256 verification.
- **Zero-dependency runtime:** Static linking + thin OS shims keep idle RSS in single-digit megabytes (`2.9–13.2 MB`) and startup in microseconds.

---

## 6. Agent-First Tool Design Principles

When 10+ AI coding agents run concurrently against a large repository, traditional developer tools fail in predictable ways: multi-second Python/Node cold starts, 40k-token stdout dumps, focus-stealing browser windows, and orphaned child processes. Every tool in `bloodtools` follows five agent-first rules:

1. **Structured & compact outputs:** Always offer `--json` for programmatic callers and compact default/summary output (`--compact`) that preserves every failure line while stripping noise (e.g. `bcomp` cuts `99.87M` raw tokens at `56.9 µs` with `0` dropped errors; `bview` shrinks DOM/page maps by `98.8%–99.5%`).
2. **Predictable exit codes & instant kill switches:** `0` = success, `1` = runtime/check failure, `2` = CLI usage error, `78` = bypassed via `B*_OFF=1`.
3. **Zero leaked daemons or browsers:** Track spawned PIDs, tear down sessions deterministically, and expose `doctor --cleanup` / `down`.
4. **Portable `< 950 KB` HTML reports:** Agent chat UIs and sandbox viewers often cap HTML previews at `1 MB` and block relative local file paths. Inline screenshots as compressed WebP data URIs, keep total HTML under `950 KB`, and apply `flex-shrink: 0` on zoomed images so lightbox previews remain crisp at 300% zoom.
5. **Thin stdio MCP servers:** Expose the same native engine over newline-delimited JSON-RPC stdio (`bview mcp`, `bbrain mcp`, `bsynth mcp`, `bcomp mcp`, `bdiff-live mcp`, `bssh mcp`) with sub-millisecond dispatch (`0.04–0.35 ms`).

---

## 7. Real-World Numbers Across Public Repositories

All measurements taken on Blood `0.0.25` release builds (`arm64` macOS & `x86_64` Linux):

| Workload / Benchmark | Public Target | Blood `0.0.25` Tool | Measured Result |
|---|---|---|---|
| Full-repo symbol & commit search | `torvalds/linux` (`1,001,463` items, `35M` LOC) | `bbrain` | **`3.19 ms`** query · **`12.16 MB`** RAM (offline) |
| Git history + semantic lookup | `microsoft/vscode` (`174,335` commits) | `bbrain` | **`5.91 ms`** query · **`1.12 ms`** incremental git refresh |
| Multi-language crash/race static scan | `microsoft/vscode` (`3.15M` LOC, `10,086` files) | `bsynth` | **`566–624 ms`** · **`26.8–33.2 MB`** RAM · **`2.41M`** chaos timelines/s |
| C/Python race & crash scan | `python/cpython` (`408k` LOC) | `bsynth` | **`202 ms`** · **`16.8 MB`** RAM |
| Full CPython 3.12 stdlib execution | `python/cpython` (`313` unmodified `Lib/test/` suites) | `bpython` | **`22,670`** passing cases (**`311/313`** 100% OK) · **`1.31x`** faster startup |
| Multi-worktree collision scan | `155` active worktrees (`272k` files) | `bdiff-live` | **`4.56 s`** full scan · **`0.12 ms`** `claim-check` · **`12.0 MB`** RAM |
| Multi-provider agent log compression | `8.46 GB` (`238,739` tool calls) | `bcomp` | **`1.28 GB/s`** · **`56.9 µs`**/call · **`99.87M`** tokens saved |
| 50-VU live HTTP load + headless QA | Local web server + headless Chrome pool | `bview` | **`34,492 req/s`** (`1.03 ms` p50) · **`2.91 MB`** idle daemon RSS |
| Encrypted remote shell + log filter | Mac `arm64` <-> Linux `x86_64` | `bssh` | **`39 µs`** RTT · **`3.91 MB`** idle RAM · **`99.92%`** remote log reduction |
| Speculative batch merge + bisect | `8–16` parallel branches | `bmerge` | **`47 ms`** 8-branch fold · **`2.41x`** parallel bisect · **`315 ms`** CAS apply |
| Cold `--release` compiler memory | Large multi-module Blood CLI | Blood `0.0.25` | **`41.7 GiB` -> `2.90 GiB`** (`< 30 s`) after `<= 450`-line split |

---

## 8. The Shipping Checklist

Before committing or cutting a release of any Blood `0.0.25` tool:

```sh
blood check                           # zero type/effect errors
blood lint                            # 0 warnings/findings
bcomp run -- blood test               # all unit tests passing
bsynth scan --repo . --json           # 0 critical race/lock/crash hazards
./<tool> torture-check --all --json   # adversarial torture suite passing
blood build --release -o <tool>       # verify < 30 s & < 3 GiB cold RSS
```

And always verify public-repo hygiene: zero local `/Users/...` or `/home/...` paths, zero private IPs or hostnames, zero secrets, and untouched `logo/` and `LICENSE`.
