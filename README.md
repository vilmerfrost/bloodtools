<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

**Live Showcase & Real-Time Speed Races:** **[bloodtools.bloodpkgs.org](https://bloodtools.bloodpkgs.org/)** *(generated in pure Blood `0.0.25`)*

A zero-UI suite of **9** native [Blood](https://blood-lang.org) (`0.0.25+`) systems tools built for high-parallelism AI coding agents — replacing slow multi-process Python wrappers, noisy context bloat, serial merge queues, blind single-timeline tests, heavy Playwright browser dumps, and cold SSH shells with sub-millisecond native binaries.

Every tool lives in its own standalone repository, compiles in ~0.2s, runs offline with tiny RAM (`2–27 MB`), ships with adversarial torture suites (`138/138` checks passing across the suite), exposes a thin stdio MCP server where applicable, and includes an instant `B*_OFF=1` escape hatch.

## The Suite (9 Tools)

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3`, `pytest`, `sandbox-exec`, Bash `selftests`, `linux-canary` & cold E2B shards | **Stages 1–4 complete:** **`22,494`** real outcomes verified across `1,271` modules (**`0`** false greens) · **`240x`–`581x`** native macOS Seatbelt pool · **`141.6x`** warm AST cache (`114 ms` / `26 MB`) · **Stage 2 `bpy`** pure-Blood Python VM (`libpython_loaded=false`, `9 MB` RSS) · **Stage 3 `bpy-aot`** **`13.4x–32.0x`** native speedup (`7 MB` RSS), **`--chaos`** (`time.sleep(5)` in **`0.17 ms`**), & **`btest watch`** · **Stage 4** E2B portable warm cache (`2.9 KB` -> `0 ms` hit), pure-Blood `pytest` (`10.9x–27.0x`) + Postgres Wire v3 `SCRAM-SHA-256` (`7 MB`), **`315.4x`** `selftests` discovery (`7.5 ms`), Linux `bwrap_pool` & `canary` · `50/50` mutations · `20/20` torture PASS |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell/MCP dumps, full-file reads & Turn-0 wallpaper | **`1.28 GB/s`** 5-provider auditor (Antigravity, Claude, Codex, Muse, Droid) · **`99.87M`** raw / **`4.35B`** context tokens saved over 14d at **`56.9 µs`** (`0` cache busts) · **`-96.3%`** task capsules (`10.8 ms`) · **`-77.0%`** `turn0-export` · `mcp`/`search`/`snapshot` compressors · `12/12` torture PASS |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | Searches the **Linux kernel (`1,001,463` items, `35M` LOC, `11.49M` postings) in `3.19 ms` (`12.16 MB` RAM)** & **VS Code (`174,335` commits) in `5.91 ms`** (`1.12 ms` git refresh) · offline `pkg/blas` hybrid semantic search · `Done != Live` (reverts, re-lands, flags) · `0.95 ms` under 600-process WAL storm (`0` lock errors) · `0.35 ms` MCP · `14/14` torture PASS |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock/TOCTOU races | **`1.05M–2.41M` chaos timelines/sec** (`2–4 MB` RAM) · scans **VS Code (`3.10M` LOC) in `624 ms` (`26.8 MB` RAM)** & CPython (`406k` LOC) in `255 ms` across **8 ecosystems** (Python, TS, Blood, Go, Rust, SQLite, GitHub Actions, Vue, Azure Bicep — `800k` chaos timelines `0` violations) · **`0.04 ms` (`40 µs`)** MCP `check_file` · `--sarif` 2.1.0 · E2E `nightwatch` verified live with `50k/50k` chaos + real unit tests · `10/10` torture PASS |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`0.12 ms`** (`119 µs`) `claim-check` · **`0.19 ms`** live cross-lane signature/flag/schema watch across 16 worktrees (`12 MB` RAM) · survived **`24,567` concurrent live reads** (`57–96 µs`, `0` crashes, `0` ghosts) · `29 µs` MCP · `8/8` torture PASS · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · **`2.41x`** parallel bisect (`--jobs 4`) · atomic **`315 ms`** CAS `apply` & **`40 ms`** `rollback` · 16-branch mixed chaos (clean + conflict + 2 poisons + pairwise) · `6/6` CAS-race & binary/symlink torture PASS |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing, 429 walls & spinning agents | **`644 MB/s`** multi-account fleet miner (`5.61 GB` / `5,932` files in **`13.1 MB` RAM**) · **`14–56 µs`** live-quota account-shift-first routing across Claude/Codex/Antigravity/Droid/Muse · **`0`** superseded models ever picked · incremental `pread` spin watcher & MCP |
| **`bssh`** | [vilmerfrost/bssh](https://github.com/vilmerfrost/bssh) | Cold `ssh`, slow `rsync`, fragile tunnels & heavy brokers | **`39 µs`** Ed25519 + ChaCha20-Poly1305 tunnel in **`3.91 MB` idle RAM** · **`99.92%`** daemon-side remote log compression · **`3.1x–4.4x`** faster delta `sync` · survivable PTYs (`6.37 ms` re-attach) · **Federated Hub** + 1-click mobile PWA switcher (`1.04 ms` switch, `0` CDNs, terminal QR pairing) · `@groups`, `auto_pick` job broker, CoW workspaces, port tunnels & MCP · `22/22` torture PASS |
| **`bview`** | [vilmerfrost/bview](https://github.com/vilmerfrost/bview) | Heavy Playwright/Node runtimes, 40k-token DOM dumps & focus-stealing browser windows | **`4.4 MB`** binary · **`2.91 MB`** idle daemon RSS · invisible `--headless=new` 10-agent isolated `BrowserContext` pool (`0` leaks, `0` windows) · **`-98.8%`–`-99.5%`** compact map/check receipts (`1 ms` warm) · `< 5 ms` multi-framework UI/API route discovery · pure-Blood geometry + WCAG 2.1 A11y hunter · **`34,492 req/s`** safe 50-VU Keep-Alive load tester + circuit breaker · Zero-Knowledge 1Password blind login + **`2 ms`** RAM `auth-clone` · `< 900 KB` human HTML report + lightbox · `32/32` torture PASS |

## Live Benchmarks

Measured on Apple Silicon macOS `arm64` and Linux `x86_64` with Blood `0.0.25` release binaries against real multi-million-line repositories (`torvalds/linux`, `microsoft/vscode`, `python/cpython`, `celery/celery`, and a 1,271-module production Python monorepo) and `8.46 GB` of local multi-provider agent transcripts.

<!-- picture -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/numbers-dark.svg">
  <img src="docs/numbers-light.svg" alt="bloodtools live benchmark summary across btest, bcomp, bbrain, bdiff-live, bsynth, bmerge, broute, and bssh" width="780">
</picture>
<!-- end picture -->

## How the 9 Engines Fit Together

```text
  Before coding  ──▶ bbrain (3.19 ms on 1M symbols offline: built, reverted, flag-OFF, or gap?)
                 ──▶ broute (14–56 µs multi-account flagship routing + 0 superseded models + spin watch)
  While coding   ──▶ bcomp  (10.8 ms -96% task capsule + 57 µs 5-provider filter + JIT Turn-0 rules)
                 ──▶ bdiff-live (0.12 ms claim-check + 0.19 ms live cross-lane contract watch, 12 MB RAM)
  Testing & proof──▶ btest  (Stage 1 zero-spawn/240x Seatbelt -> Stage 2 bpy -> Stage 3 AOT/--chaos -> Stage 4 E2B/pytest/PG/selftests/canary)
                 ──▶ bsynth (1M/sec chaos prover + 624 ms VS Code scanner + 40 µs MCP + nightwatch self-healing)
                 ──▶ bview  (invisible 10-agent headless Chrome pool + -99.3% QA receipts + 31k req/s safe load + 3 ms PNG diff + ZK 1Password login)
  Remote & fleet ──▶ bssh   (39 µs encrypted tunnel + 99.9% remote filter + Federated Hub + auto_pick broker + mobile PWA)
  Landing        ──▶ bmerge (batch fold + parallel O(log N) poison/pairwise bisect + atomic CAS apply/rollback)
```

## Install All 9 Tools (macOS & Linux)

Requires [Blood `0.0.25+`](https://blood-lang.org) (`blood` on `PATH`) and `git` (plus a C compiler for `btest` and `bssh`'s tiny POSIX shims).

```sh
git clone https://github.com/vilmerfrost/bloodtools.git
cd bloodtools
./install.sh                    # builds & installs all 9 tools into ~/.local/bin
./install.sh btest bview bssh   # or install specific tools only
```

Set `PREFIX=/custom/bin` to change the install destination, or `SRC_DIR=/path/to/blood` to build from existing local checkouts.

## License

[MIT](LICENSE) — Vilmer Frost (2026).
