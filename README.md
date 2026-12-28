<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

**Live Showcase & Real-Time Speed Races:** **[bloodtools.bloodpkgs.org](https://bloodtools.bloodpkgs.org/)** *(generated in pure Blood `0.0.25`)* · **Docs & Tool Directory:** **[bloodtools.bloodpkgs.org/docs/](https://bloodtools.bloodpkgs.org/docs/)** · **When to Build in Blood:** [BLOOD_FIRST.md](BLOOD_FIRST.md) · **Field Guide:** [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) · **Agent Skill:** [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md)

A zero-UI suite of **all 9 prebuilt tools + optional `bpython`** (`v0.3.0` prebuilt, `bpython` available from source) — **10** native [Blood](https://blood-lang.org) (`0.0.25+`) systems tools built for high-parallelism AI coding agents, replacing slow multi-process Python wrappers, noisy context bloat, serial merge queues, blind single-timeline tests, heavy Playwright browser dumps, and cold SSH shells with sub-millisecond native binaries.

### Source CLI v0.4.0

Run `bloodtools versions --json` for one inventory of the running hub, nine core tools and optional `bpython`. Omit `--json` for text. Each row gives the tool name, resolved executable path, embedded version or stage label, SHA-256 and `ok`. The report also includes `hub_version`, `platform`, `install_dir` and `elapsed_ms`.

The hub resolves siblings first and then searches PATH. It reads embedded markers without running tools. An unknown version, missing executable or missing `stdlib/` beside the resolved Python binary yields `ok: false`. Use `doctor` for execution and import checks.

Warm runs reuse hashes and versions from `$XDG_CACHE_HOME/bloodtools/versions-cache.json` (default `~/.cache/bloodtools/versions-cache.json`). Entries use resolved paths, file identity, size and nanosecond modification and change times. The hub replaces the cache atomically. Run `bloodtools versions --no-cache --json` to rehash every binary before comparing with trusted digests.

### What's New in `v0.3.0`

- **Suite-Wide Hardening (`148/148` torture PASS):** All Pass-1, Pass-2, and Audit #3 correctness, security, and precision fixes landed across all 10 repos.
- **`btest` (`178/178` stock-pytest parity):** Discovery, lifecycle error reporting, `-k` selection, and `BTEST_OFF=1` bypass status parity across both engines (`31/31` torture, `50/50` mutations).
- **`broute` (`304x` faster cache):** Owner-only (`0600`) quota cache with deduplicated merged snapshots and `304x` faster cache reads.
- **`bdiff-live` (`-98.1%` noise):** Tightened claim-check and `--active-only` precision with valid JSON kill-switch behavior (`BDIFF_LIVE_OFF=1`).
- **`bssh` (`--timeout`):** Hard remote and client `--timeout` deadlines on `exec` and `run` (exit `124`, `23/23` torture).
- **`bbrain` (`--jsonl`):** Standalone and stdin JSONL memory ingest (`15/15` torture).
- **`bcomp` (JSON bypass):** Structured JSON passes through untouched by default (`--force-compress` overrides) plus OS-cwd relative path resolution.
- **Installer & CLI (`--sha256` & `--with-bpython`):** 64-hex-digit release pinning, optional `bpython` + `stdlib/` install with live `import json` verification, and symlink-aware `bloodtools doctor`.

Every tool lives in its own standalone repository, compiles in seconds, runs offline with tiny RAM (`2–34 MB` in published benchmarks), ships with adversarial torture suites (`148/148` checks in the v0.3.0 release across the 8 tools that have one; `broute` relies on unit tests), exposes a thin stdio MCP server across 7 tools (`bview`, `bbrain`, `bsynth`, `bcomp`, `bdiff-live`, `bssh`, `broute`), and includes per-tool kill switches (`BVIEW_OFF=1` exits `78` except `--version`/`doctor`; `BSSH_OFF=1` exits `78` on `exec`/`up`/`run`/`ping` while `status`/`doctor` still run; `BTEST_OFF=1` falls back to stock `python3`/`pytest`/`bash` for `run`/`pytest`/`selftests` (`shard`, `canary` or a missing runner exit `78`, never silent `0`); `BSYNTH_OFF=1` disables `pr-check`/`nightwatch`/MCP only, not `scan`; `BDIFF_OFF=1` or `BDIFF_LIVE_OFF=1` disables `claim-check` (exit `0`, valid JSON under `--json`) & MCP only, not `scan`; `BMERGE_OFF=1` makes `apply`/`rollback` report `REFUSED_OFF` and exit `0`, not `plan`/`bisect`; `BROUTE_OFF=1` disables `pick`/MCP only, not `spin-check`/`quota`; `BCOMP_OFF=1` passes through the wrapped exit code; `BBRAIN_OFF=1` disables MCP only; `bpython` has no kill switch).

## The Suite (All 9 Prebuilt Tools + Optional `bpython`)

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3`, `pytest`, `sandbox-exec`, Bash `selftests`, `linux-canary` & cold E2B shards | **Stages 1–7B complete:** **`22,494`** real outcomes verified across `1,271` modules (**`0`** false greens) · **`240x`–`581x`** native macOS Seatbelt pool · **`141.6x`** warm AST cache · **Stage 2–5 `bpy`** pure-Blood Python VM (`libpython_loaded=false`, `9 MB` RSS) · **Stage 3 `bpy-aot`** **`13.4x–36.7x`** native speedup, **`--chaos`** (`time.sleep(5)` in **`0.17 ms`**), & **`btest watch`** · **Stage 4–6** E2B portable warm cache (`2.9 KB` -> `0 ms` hit), **`315.4x`** `selftests` discovery (`7.5 ms`), pure-Blood Postgres Wire v3 Turbo `SAVEPOINT`/rollback + `--jobs 8` (**`12.4x–31.7x`** faster cold PG17, **`1,176x–1,957x`** warm) · **Stage 7B** persistent `bpython` worker pool + pure-Blood `bpy_pg` bridge (`238/270` real Docker PG17 modules, `0` `python3` spawns), function-level `fn_hash` cache, `--compact` (`-89%` to `-97%` tokens), `--flake-check` radar, & `--strict-blood` · `50/50` mutations · **`31/31` torture PASS** |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell/MCP dumps, full-file reads & Turn-0 wallpaper | **`1.28 GB/s`** 5-provider auditor (Antigravity, Claude, Codex, Muse, Droid) · **`99.87M`** raw / **`4.35B`** context tokens saved over 14d at **`56.9 µs`** (`0` cache busts) · compresses by default even in non-TTY agent shells (`--raw`/`--verbatim` for raw) · **`-96.3%`** task capsules (`10.8 ms`, now supporting `.c`/`.h`/`.cpp`/`.vue`/`.bicep`) · **`-77.0%`** `turn0-export` · `mcp`/`search`/`snapshot` compressors · JSON passes through untouched (`--force-compress` overrides) · 32 MiB RAM cap per stream · `15/15` torture PASS |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | Searches the **Linux kernel (`1,001,463` items, `35M` LOC, `11.49M` postings) in `3.19 ms` (`12.16 MB` RAM)** & **VS Code (`174,335` commits) in `5.91 ms`** (`1.12 ms` git refresh) · offline `pkg/blas` hybrid semantic search · expands leading `~/` via `$HOME` & auto-creates parent dirs · `Done != Live` (reverts, re-lands, flags) · `0.95 ms` under 600-process WAL storm (`0` lock errors) · `0.35 ms` MCP · `index --jsonl` for your own notes · `15/15` torture PASS |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock/TOCTOU races | **`1.05M–2.41M` chaos timelines/sec** (`2–4 MB` RAM) · scans **VS Code (`3.15M` LOC) in `566 ms` (`33.2 MB` RAM)**, **CPython (`408k` LOC) in `202 ms` (`16.8 MB`)**, & **Linux (`72k` files) in `487 ms` (`12 MB`)** across **8 ecosystems** · **`0.04 ms` (`40 µs`)** MCP `check_file` · `--sarif` 2.1.0 · E2E `nightwatch` · `12/12` torture PASS |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`0.12 ms`** (`119 µs`) cached `claim-check` (`~20 ms` live `--repo`) · **`0.19 ms`** live cross-lane watch · scans **`155` active worktrees (`272k` files, `7.6M` auto-merges) in `4.56 s`** with O(1) `LOCKFILE_CONTENTION` (`0` hangs) · survived **`24,567` concurrent live reads** (`57–96 µs`) · `29 µs` MCP · `10/10` torture PASS · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · **`2.41x`** parallel bisect (`--jobs 4`) · atomic **`315 ms`** CAS `apply` & **`40 ms`** `rollback` · 16-branch mixed chaos (clean + conflict + 2 poisons + pairwise) · `--sync-worktree` & `--retry-failed` · `8/8` CAS-race & binary/symlink torture PASS |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing, 429 walls & spinning agents | **`644 MB/s`** multi-account fleet miner (`5.61 GB` / `5,932` files in **`13.1 MB` RAM**) · **`14–56 µs`** live-quota account-shift-first routing across Claude/Codex/Antigravity/Droid/Muse · **`0`** superseded models ever picked · `--merge-quota` across machines · incremental `pread` spin watcher & MCP |
| **`bssh`** | [vilmerfrost/bssh](https://github.com/vilmerfrost/bssh) | Cold `ssh`, slow `rsync`, fragile tunnels & heavy brokers | **`39 µs`** Ed25519 + ChaCha20-Poly1305 tunnel in **`3.91 MB` idle RAM** · **`99.92%`** daemon-side remote log compression · **`3.1x–4.4x`** faster delta `sync` · survivable PTYs (`6.37 ms` re-attach) · **Federated Hub** + 1-click mobile PWA switcher (`1.04 ms` switch, `0` CDNs, terminal QR pairing) · `@groups`, `auto_pick` job broker, CoW workspaces, port tunnels & MCP · hard `--timeout` (exit `124`) · `23/23` torture PASS |
| **`bview`** | [vilmerfrost/bview](https://github.com/vilmerfrost/bview) | Heavy Playwright/Node runtimes, 40k-token DOM dumps & focus-stealing browser windows | **`4.5 MB`** binary · **`2.91 MB`** idle daemon RSS · invisible `--headless=new` 10-agent isolated `BrowserContext` pool (`0` leaks, `0` windows) · **`-98.8%`–`-99.5%`** compact map/check receipts (`1 ms` warm) · `< 5 ms` multi-framework UI/API route discovery · pure-Blood geometry + WCAG 2.1 A11y hunter · **`34,492 req/s`** safe 50-VU Keep-Alive load tester + circuit breaker · Zero-Knowledge 1Password blind login + **`2 ms`** RAM `auth-clone` · `< 950 KB` sharp WebP human HTML report + 300% lightbox zoom · `36/36` torture PASS |

> **Optional 10th tool — [`bpython`](https://github.com/vilmerfrost/bpython)** *(fork of `jgarzik/bpython`, MIT)*: Free-threaded pure-Blood Python 3.12 runtime (`22,670` passing CPython `Lib/test/` cases, `311/313` suites 100% OK) + persistent `--btest-worker`. Use `--with-bpython` to include it (all **9 prebuilt tools + optional `bpython`** = `10` tools in the suite).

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
                 ──▶ bdiff-live (0.12 ms cached / ~20 ms live claim-check + 0.19 ms cross-lane watch, 12 MB RAM)
  Testing & proof──▶ btest  (Stages 1–7B: zero-spawn/240x Seatbelt -> bpy -> AOT/--chaos -> E2B/PG -> bpython pool + fn_hash/--compact/--flake-check)
                 ──▶ bsynth (1M/sec chaos prover + 566 ms VS Code scanner + 40 µs MCP + nightwatch self-healing)
                 ──▶ bview  (invisible 10-agent headless Chrome pool + -99.3% QA receipts + 34,492 req/s safe load + 3 ms PNG diff + ZK 1Password login)
  Remote & fleet ──▶ bssh   (39 µs encrypted tunnel + 99.9% remote filter + Federated Hub + auto_pick broker + mobile PWA)
  Landing        ──▶ bmerge (batch fold + parallel O(log N) poison/pairwise bisect + atomic CAS apply/rollback)
```

## 1-Line Install (macOS `arm64` & Linux `x86_64`)

Prebuilt, SHA-256 verified release binaries for **all 9 prebuilt tools + optional `bpython`** (`v0.3.0` prebuilt, `bpython` available from source) — installs in `< 2 s` into `~/.local/bin` with **zero Blood compiler** and **zero `sudo`**:

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh
```

### Single-File Drop-In (E2B Sandboxes, Containers & VPS)

Downloads the single self-contained `BLDTLS01` multi-call executable (`bloodtools`) and symlinks all 9 tools to it (extracts each tool once on first use into `${XDG_CACHE_HOME:-$HOME/.cache}/bloodtools/<sha12>/<tool>` with SHA-256 verification):

```sh
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --single-file
```

### Options & Building From Source

```sh
# Install specific tools or a custom prefix
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --prefix /usr/local/bin --tool btest --tool bview

# Build from source (automatic fallback on unsupported architectures; requires Blood 0.0.25+ & git)
curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- --from-source
```

### Pin a release or include Python

`--sha256 HEX` overrides `BLOODTOOLS_SHA256`. Supply exactly 64 hexadecimal digits from a trusted source for the selected version, platform and asset. The tar archive and single-file bundle have different digests. The installer compares the pin directly before extraction or installation. Without a pin it verifies against the release's `SHA256SUMS`. Pinned installs reject `--from-source` and disable source fallback.

```sh
# v0.2.0 tar archive for Apple Silicon only
sh install.sh --version v0.2.0 --sha256 c439dc41ae5c9dc9ecf0cd9a4a1d77e0908770fc23463647204661fb1b8b2640

# Build the optional runtime alongside the selected tools
sh install.sh --from-source --with-bpython --prefix "$HOME/.local/bin"
```

`--prefix` names the binary directory. `--with-bpython` installs the optional runtime there, with its standard library in `stdlib/` beside it. If the release has no complete runtime, an unpinned install with Blood and Git builds it from [bpython](https://github.com/vilmerfrost/bpython). Otherwise the installer reports the omission and prints source instructions. It only reports success after `bpython` runs `import json`, and it never replaces a `stdlib/` directory that isn't Python's. `bpython` always stays a separate binary, because a single-file bundle can't carry `stdlib/`. On macOS, install the headers with `brew install openssl xz`.

Run `sh tests/install.sh` for offline pin and optional runtime checks.

### Unified `bloodtools` CLI (`cli/`)

Every install ships the pure-Blood `bloodtools` hub & multi-call CLI:

```sh
bloodtools list                  # status table for all 9 tools (add --json for scripts)
bloodtools doctor                # verify PATH, tool health (bpython must import json), blood, chrome/chromium, docker
bloodtools verify                # verify SHA-256 of every embedded binary in a packed bundle
bloodtools unpack --prefix DIR   # extract & verify all embedded binaries from a single-file bundle
bloodtools mcp-config [all|bview|bbrain|bsynth|bcomp|bdiff-live|bssh|broute]
```

## License

[MIT](LICENSE) — Vilmer Frost (2026).
