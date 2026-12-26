<picture>
  <source media="(prefers-color-scheme: dark)" srcset="logo/wordmark-dark.svg">
  <img src="logo/wordmark-light.svg" alt="bloodtools" height="56">
</picture>

A zero-UI suite of native [Blood](https://blood-lang.org) (`0.0.23+`) systems tools built for high-parallelism AI coding agents — replacing slow multi-process Python wrappers, noisy context bloat, serial merge queues, and blind single-timeline testing with sub-millisecond native binaries.

Every tool lives in its own standalone repository, compiles in ~0.2s, runs offline with tiny RAM (`2–21 MB`), ships with adversarial torture tests, and includes an instant `B*_OFF=1` escape hatch.

## The Suite

| Tool | Repo | What It Replaces | Measured Headline |
|---|---|---|---|
| **`btest`** | [vilmerfrost/btest](https://github.com/vilmerfrost/btest) | Cold `python3` + `sandbox-exec` test storms | **`240x`–`581x`** faster real macOS Seatbelt pool (`26.67s -> 0.11s`, `850/850` kernel match) · `20.3 ms` discovery of 1,269 files · `42x` warm cache hits (`93.7 ms` / `21 MB` RAM) · `0` false greens |
| **`bcomp`** | [vilmerfrost/bcomp](https://github.com/vilmerfrost/bcomp) | Noisy shell dumps, full-file reads & Turn-0 wallpaper | **`1.07 GB/s`** transcript auditor · **`-96.3%`** task capsules in **`10.8 ms`** · **`-77.0%`** Turn-0 plan · **`1.48B`** projected context tokens saved over 14d (`0.087 ms` median, `0` cache busts, `4/4` torture PASS) |
| **`bbrain`** | [vilmerfrost/bbrain](https://github.com/vilmerfrost/bbrain) | Slow online dupe hints & repeated rebuilds | **`3.97 ms`** offline "Already Built vs. Gap" query across **83,093 items** (**11,978** commits, 66k symbols, todos, specs, decisions) · **`1.13 ms`** git refresh · `11 MB` RAM · `8/8` Done≠Live torture PASS |
| **`bdiff-live`** | [vilmerfrost/bdiff-live](https://github.com/vilmerfrost/bdiff-live) | Late merge-train surprises across parallel worktrees | **`0.19 ms`** (`189 µs`) incremental cross-lane signature-break detection in **`12.0 MB` RAM** across 16 live worktrees · silent on half-saved syntax · `3/3` torture PASS · `0` secret leaks |
| **`bmerge`** | [vilmerfrost/bmerge](https://github.com/vilmerfrost/bmerge) | Serial one-by-one merge queues | Folds **8 clean branches in `47 ms` -> `1` gate run** · **`2.41x`** parallel bisect speedup · pinpoints single poison branches & pairwise interactions · consumes `bdiff-live` ordering hints |
| **`bsynth`** | [vilmerfrost/bsynth](https://github.com/vilmerfrost/bsynth) | Single-timeline tests missing crash/lock races | **`1,053,689` chaos timelines/sec** in **`2.06 MB` RAM** · auto-shrinks races to **`2–4`-step** deterministic replay proofs · scans **397k lines in `784 ms`** for crash & concurrency hazards |
| **`broute`** | [vilmerfrost/broute](https://github.com/vilmerfrost/broute) | Guesswork model routing & stuck spinning agents | **`736 MB/s`** win-rate miner (`11.1 MB` RAM) · **`5–17 µs`** qualification-before-quota routing · live 3-signature spin-loop detector |

## Live Benchmarks

Measured on Apple Silicon macOS with Blood `0.0.23` release binaries against real multi-thousand-file repositories and 4.24 GB of local agent transcripts.

<!-- picture -->
<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/numbers-dark.svg">
  <img src="docs/numbers-light.svg" alt="bloodtools live benchmark summary across btest, bcomp, bbrain, bdiff-live, bsynth, bmerge, and broute" width="780">
</picture>
<!-- end picture -->

## How the 7 Engines Fit Together

```text
  Before coding  ──▶ bbrain (3.97 ms offline: already built, reverted, flag-OFF, or real gap?)
                 ──▶ broute (5–17 µs qualified model pick + live spin-loop detector)
  While coding   ──▶ bcomp  (10.8 ms -96% task capsule + 0.04 ms shell filter + JIT rules)
                 ──▶ bdiff-live (0.19 ms live cross-lane signature & conflict watch, 12 MB RAM)
  Testing & proof──▶ btest  (zero-spawn Python + 240x–581x Seatbelt pool + AST skip cache)
                 ──▶ bsynth (1M/sec chaos prover + 784 ms repo crash/race scanner)
  Landing        ──▶ bmerge (8 lanes in 1 gate cycle + parallel O(log N) poison/pairwise bisect)
```

## Install All 7 Tools (macOS & Linux)

Requires [Blood `0.0.23+`](https://blood-lang.org) (`blood` on `PATH`) and `git` (plus a C compiler for `btest`'s tiny OS shim).

```sh
git clone https://github.com/vilmerfrost/bloodtools.git
cd bloodtools
./install.sh                    # builds & installs all 7 tools into ~/.local/bin
./install.sh bcomp bbrain       # or install specific tools only
```

Set `PREFIX=/custom/bin` to change the install destination, or `SRC_DIR=/path/to/blood` to build from existing local checkouts.

## License

[MIT](LICENSE) — Vilmer Frost (2026).
