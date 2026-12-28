<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

**Live Showcase & Real-Time Speed Races:** **[bloodtools.bloodpkgs.org](https://bloodtools.bloodpkgs.org/)** *(generated in pure Blood `0.0.25`)* · **Docs & Tool Directory:** **[bloodtools.bloodpkgs.org/docs/](https://bloodtools.bloodpkgs.org/docs/)** · **When to Build in Blood:** [BLOOD_FIRST.md](BLOOD_FIRST.md) · **Field Guide:** [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) · **Agent Skill:** [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md)

A zero-UI suite of **all 9 prebuilt tools + optional `bpython`** (`v0.4.0` prebuilt, `bpython` available from source) — **10** native [Blood](https://blood-lang.org) (`0.0.25+`) systems tools built for high-parallelism AI coding agents, replacing slow multi-process Python wrappers, noisy context bloat, serial merge queues, blind single-timeline tests, heavy Playwright browser dumps, and cold SSH shells with sub-millisecond native binaries.

### What's New in `v0.4.0` (`169/169` Torture PASS + `45/45` `broute` Unit Tests)

- **`btest` (`32/32` torture + `50/50` mutate):** `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>` affected-test selection, `--progress-jsonl` live streaming, and `cache merge` across shards.
- **`bmerge` (`9/9` torture):** `--overlap-strategy split` with transitive `--depends`, `--branch-meta` commit trailers, `verify-remote` CAS pre-flight, and `rollback --sync-worktree` with linked worktree check.
- **`bcomp` (`16/16` torture):** Native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`), `--session <id>` delta (`-98.7%`), `pack --slices`, and NDJSON/NUL bypass.
- **`bdiff-live` (`11/11` torture):** `export-active --json`, `--merge-remote` multi-host conflict detection, `MIGRATION_COLLISION`, and extended `MANIFEST_CONTENTION`.
- **`bbrain` (`19/19` torture):** `< 50 ms` git-watermark refresh (`--full` to force rebuild), capped top-level `"warnings"` (+ `warnings_omitted`), `--workspace-config`, and `REMOVED` detection.
- **`broute 1.1` (`45/45` unit tests):** `0.18 ms` pure-quality skill routing (0% cost penalty), multi-account failover, T3 SQLite + outcomes snapshot, per-account pooling, `claude-fable-*` exclusion, `quota --remote`, and burn-rate ETA.
- **`bsynth` (`13/13` torture):** Whole-file default `pr-check`, opt-in `--changed-lines-only`, and audited non-CRITICAL `# bsynth-ok: <reason>` suppressions.
- **`bssh 1.1` (`32/32` torture):** `0.49 ms` PTY resume, `known_hosts` TOFU, `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all`, non-TTY `stdin` EOF, `--policy <toml>` (`exit 77`), outbound phone relay / Face ID Passkey, and zero-bloat Red & Black Web/PWA UI.
- **`bview` (`37/37` torture):** Self-healing `suggested_refs` + `auth_redirected`, zero-image clean `--baseline --diff-only` + `<= 60 KB` cropped WebP diff, and slim `5.9 KB` MCP `tools/list`.
- **`bloodtools` CLI (`v0.4.0`):** Single-spawn `< 1 ms` `bloodtools versions --json` inventory with atomic XDG stat-validated cache (`--no-cache` to rehash).

Run `bloodtools versions --json` for one inventory of the running hub, nine core tools and optional `bpython` (omit `--json` for text). Warm runs reuse hashes and versions from `$XDG_CACHE_HOME/bloodtools/versions-cache.json` (default `~/.cache/bloodtools/versions-cache.json`) validated by resolved path, file identity, size and nanosecond timestamps; pass `--no-cache` to rehash every binary.

Every tool lives in its own standalone repository, compiles in seconds, runs offline with tiny RAM (`2–34 MB` in published benchmarks), ships with adversarial torture suites (**`169/169`** checks in `v0.4.0`: `bview` `37` · `btest` `32` + `50/50` mutate · `bssh` `32` · `bbrain` `19` · `bcomp` `16` · `bsynth` `13` · `bdiff-live` `11` · `bmerge` `9`; plus `broute` `45/45` unit tests), exposes a thin stdio MCP server across 7 tools (`bview`, `bbrain`, `bsynth`, `bcomp`, `bdiff-live`, `bssh`, `broute`), and includes per-tool kill switches (`BVIEW_OFF=1` exits `78` except `--version`/`doctor`; `BSSH_OFF=1` exits `78` on `exec`/`up`/`run`/`ping` while `status`/`doctor` still run; `BTEST_OFF=1` falls back to stock `python3`/`pytest`/`bash` for `run`/`pytest`/`selftests` (`shard`, `canary` or a missing runner exit `78`, never silent `0`); `BSYNTH_OFF=1` disables `pr-check`/`nightwatch`/MCP only, not `scan`; `BDIFF_OFF=1` or `BDIFF_LIVE_OFF=1` disables `claim-check` (exit `0`, valid JSON under `--json`) & MCP only, not `scan`; `BMERGE_OFF=1` makes `apply`/`rollback` report `REFUSED_OFF` and exit `0`, not `plan`/`bisect`; `BROUTE_OFF=1` disables `pick`/MCP only, not `spin-check`/`quota`; `BCOMP_OFF=1` passes through the wrapped exit code; `BBRAIN_OFF=1` disables MCP only; `bpython` has no kill switch).

## The Suite (All 9 Prebuilt Tools + Optional `bpython`)

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3`, `pytest`, `sandbox-exec`, Bash `selftests`, `linux-canary` & cold E2B shards | **Stages 1–7B + `v0.4.0`:** **`22,494`** real outcomes verified across `1,271` modules (**`0`** false greens) · **`240x`–`581x`** native macOS Seatbelt pool · **`141.6x`** warm AST cache · **Stage 2–5 `bpy`** pure-Blood Python VM (`libpython_loaded=false`, `9 MB` RSS) · **Stage 3 `bpy-aot`** **`13.4x–36.7x`** native speedup, **`--chaos`** (`time.sleep(5)` in **`0.17 ms`**), & **`btest watch`** · **Stage 4–6** E2B portable warm cache (`2.9 KB` -> `0 ms` hit), **`315.4x`** `selftests` discovery (`7.5 ms`), pure-Blood Postgres Wire v3 Turbo `SAVEPOINT`/rollback + `--jobs 8` (**`12.4x–31.7x`** faster cold PG17, **`1,176x–1,957x`** warm) · **Stage 7B** persistent `bpython` worker pool + `bpy_pg` bridge (`238/270` real Docker PG17 modules, `0` `python3` spawns), `--cache-shared` WAL (`5s` backoff + uncached fallback), `--changed-from <ref>`, `--progress-jsonl`, `cache merge`, `--compact` (`-89%` to `-97%`), `--flake-check`, & `--strict-blood` · `50/50` mutations · **`32/32` torture PASS** |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell/MCP dumps, full-file reads & Turn-0 wallpaper | **`1.28 GB/s`** 5-provider auditor (Antigravity, Claude, Codex, Muse, Droid) · **`99.87M`** raw / **`4.35B`** context tokens saved over 14d at **`56.9 µs`** (`0` cache busts) · native domain compressors (`vitest`/`jest`, `tsc`/`vue-tsc`, `gh` CI job headers, `docker`/`psql`, `blood`) · `--session <id>` delta (**`-98.7%`**) · **`-96.3%`** `pack --slices` task capsules (`10.8 ms`) · **`-77.0%`** `turn0-export` · JSON / NDJSON / NUL bypass (`--force-compress` overrides) · 32 MiB RAM cap per stream · **`16/16` torture PASS** |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | Searches the **Linux kernel (`1,001,463` items, `35M` LOC, `11.49M` postings) in `3.19 ms` (`12.16 MB` RAM)** & **VS Code (`174,335` commits) in `5.91 ms`** · **`< 50 ms`** git-watermark refresh (`--full`) · capped top-level `"warnings"` (+ `warnings_omitted`) · `--workspace-config` · `REMOVED` & `Done != Live` detection · `0.95 ms` under 600-process WAL storm (`0` lock errors) · `0.35 ms` MCP · `index --jsonl` · **`19/19` torture PASS** |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock/TOCTOU races | **`1.05M–2.41M` chaos timelines/sec** (`2–4 MB` RAM) · scans **VS Code (`3.15M` LOC) in `566 ms` (`33.2 MB` RAM)**, **CPython (`408k` LOC) in `202 ms` (`16.8 MB`)**, & **Linux (`72k` files) in `487 ms` (`12 MB`)** across **8 ecosystems** · whole-file default `pr-check` + opt-in `--changed-lines-only` + audited non-CRITICAL `# bsynth-ok: <reason>` · **`0.04 ms` (`40 µs`)** MCP `check_file` · `--sarif` 2.1.0 · E2E `nightwatch` · **`13/13` torture PASS** |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`0.12 ms`** (`119 µs`) cached `claim-check` (`~20 ms` live `--repo`) · `export-active --json` + `--merge-remote` multi-host sync · `MIGRATION_COLLISION` & extended `MANIFEST_CONTENTION` · scans **`155` active worktrees (`272k` files, `7.6M` auto-merges) in `4.56 s`** (`0` hangs) · survived **`24,567` concurrent live reads** (`57–96 µs`) · `29 µs` MCP · **`11/11` torture PASS** · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · `--overlap-strategy split` (transitive `--depends`) · `--branch-meta` trailers · `verify-remote` CAS · **`2.41x`** parallel bisect (`--jobs 4`) · atomic **`315 ms`** CAS `apply` & **`40 ms`** `rollback --sync-worktree` (+ linked worktree check) · **`9/9` torture PASS** |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing, 429 walls & spinning agents | **`broute 1.1`:** **`0.18 ms`** pure-quality skill routing (**0% cost penalty**) · multi-account failover + per-account pooling · T3 SQLite + outcomes snapshot · `claude-fable-*` exclusion · `quota --remote` + burn-rate ETA · **`644 MB/s`** fleet miner (`13.1 MB` RAM) · incremental `pread` spin watcher & MCP · **`45/45` unit tests PASS** |
| **`bssh`** | [vilmerfrost/bssh](https://github.com/vilmerfrost/bssh) | Cold `ssh`, slow `rsync`, fragile tunnels & heavy brokers | **`bssh 1.1`:** **`39 µs`** Ed25519 + ChaCha20-Poly1305 tunnel (`3.91 MB` idle RAM) · **`0.49 ms`** PTY resume · `known_hosts` TOFU · `offload --back` (`O_NOFOLLOW`), `cp`, `mirror`, `upgrade @all` · non-TTY `stdin` EOF · `--policy <toml>` (`exit 77`) · outbound phone relay / Face ID Passkey · zero-bloat Red & Black Web/PWA UI · **`99.92%`** remote log compression · hard `--timeout` (`exit 124`) · **`32/32` torture PASS** |
| **`bview`** | [vilmerfrost/bview](https://github.com/vilmerfrost/bview) | Heavy Playwright/Node runtimes, 40k-token DOM dumps & focus-stealing browser windows | **`4.5 MB`** binary · **`2.91 MB`** idle daemon RSS · invisible 10-agent Chrome pool · self-healing `suggested_refs` + `auth_redirected` · zero-image clean `--baseline --diff-only` + **`<= 60 KB`** cropped WebP diff · slim **`5.9 KB`** MCP `tools/list` · **`-98.8%`–`-99.5%`** compact map/check receipts · **`34,492 req/s`** safe 50-VU load tester · blind 1Password login + `2 ms` `auth-clone` · **`37/37` torture PASS** |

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

Prebuilt, SHA-256 verified release binaries for **all 9 prebuilt tools + optional `bpython`** (`v0.4.0` prebuilt, `bpython` available from source) — installs in `< 2 s` into `~/.local/bin` with **zero Blood compiler** and **zero `sudo`**:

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
bloodtools versions --json       # single-spawn < 1 ms fleet versions & SHA-256 inventory (--no-cache to rehash)
bloodtools list                  # status table for all 9 tools (add --json for scripts)
bloodtools doctor                # verify PATH, tool health (bpython must import json), blood, chrome/chromium, docker
bloodtools verify                # verify SHA-256 of every embedded binary in a packed bundle
bloodtools unpack --prefix DIR   # extract & verify all embedded binaries from a single-file bundle
bloodtools mcp-config [all|bview|bbrain|bsynth|bcomp|bdiff-live|bssh|broute]
```

## License

[MIT](LICENSE) — Vilmer Frost (2026).
