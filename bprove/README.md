# bprove 0.1.0

Shows that a fix is one. bprove runs the same command at the same time on two sides: in a throwaway checkout of the commit
without the fix (the base), and in your checkout as it is now, with all open edits (the head). The fix is proven when the
command fails on the base and passes on the head.

```sh
bprove --base main -- blood test
bprove --base HEAD -- pytest tests/test_login.py       # the fix is not committed yet
bprove --base main --repeat 5 --timeout 2m --json -- npm test
bprove --base main --expect-base-pass -- npm test      # a change that must not alter anything
```

```text
bprove PROVEN_RED_TO_GREEN: the command fails on the base and passes on the head
  base c8af70e396b0: exit 1, 812.4 ms
  head 5909e486fe61: exit 0, 798.0 ms, tree cdbce91a...
  total 843.1 ms, of which bprove 30.7 ms (cold base of 85 files)
end of the output on the base:
    the answer is 41
```

## What a proof does not say

Any end of the command on the base that is not 0 counts as red. bprove cannot know every reason it was red:

- If a command-referenced file exists only in the head and not on the base (and was not passed via `--carry-tests`),
  bprove refuses `PROVEN_RED_TO_GREEN`, returns `UNPROVEN_MISSING_ON_BASE` (exit `1`), names the missing file, and advises
  `--carry-tests <path>`.
- When `--base` fails with missing-file diagnostics referencing head-only non-production files, bprove checks them
  empirically on a disposable base checkout. Head-only production source files under `src/`, `lib/`, `pkg/`, `cmd/`,
  `app/`, `internal/`, and `core/` (that are not test files) are never classified as missing tests, so adding a missing
  production helper still proves `PROVEN_RED_TO_GREEN`.
- When a `pytest` command exits `5` (`no tests ran` / `collected 0 items`) on `--base`, bprove refuses
  `PROVEN_RED_TO_GREEN` as `UNPROVEN_MISSING_ON_BASE` because `--base` ran zero tests.
- Empirical counterfactual verification also checks uncarried head-only, modified, and deleted files in test, check,
  fixture, mock, data, golden, snapshot, and sample directories (`tests/`, `test/`, `__tests__/`, `spec/`, `specs/`, `t/`,
  `fixtures/`, `fixture/`, `__fixtures__/`, `testdata/`, `mocks/`, `__mocks__/`, `stubs/`, `golden/`, `goldens/`,
  `snapshots/`, `__snapshots__/`, and—outside production source directories—`checks/`, `check/`, `verify/`, `ci/`, `qa/`,
  `integration/`, `e2e/`, `acceptance/`, `regression/`, `data/`, `cases/`, `samples/`, `sample/`, regardless of extension),
  standalone fixture/data files outside production source directories—matching `.snap`, `.golden`, `.expected`, `.dat`,
  `.csv`, or `.tsv` by extension, or matching `expected*` / `fixture*` / `golden*` / `snapshot*` (including separator-bounded
  `*_expected`, `*-expected`, `*.expected.*`, etc.) when extensionless or using a recognized data/fixture extension (`.txt`,
  `.json`, `.yaml`, `.yml`, `.toml`, `.csv`, `.tsv`, `.xml`, `.snap`, `.golden`, `.expected`, `.out`, `.in`, `.sql`, `.html`,
  `.md`, `.dat`, `.ini`, `.cfg`, `.conf`, `.bin`, `.raw`)—any file with one of those recognized data/fixture extensions
  outside production source directories when at least one head-only test file is present, and test-marked files outside
  production source directories, as well as modified or deleted existing test, fixture, data, and runner files (including
  directly invoked scripts outside production source directories) even when no new test file was added. If applying those changes—copying
  added/modified candidates and removing deleted candidates—turns `--base` green without production edits, or if adding
  head-only test/fixture/data files changes how `--base` fails (normalizing only explicit runner timing/duration phrases
  like `elapsed: 11 ms` while preserving assertion operands like `expected=10ms got=12ms`), binary-search bisection
  isolates minimal culprits (with a bounded budget and an explicit superset warning if truncated). Tightening an existing
  test or deleting an obsolete test alongside a genuine production fix still proves `PROVEN_RED_TO_GREEN` as long as
  `--base` stays red, and guarded references adding extra non-error diagnostic lines on stdout or stderr preserve a
  genuine red-to-green proof when the base failure remains intact.
- Counterfactual discovery is bounded by those directories, content markers, and pytest exit `5`; a custom runner reading
  new non-test files from an unrecognized directory can still require explicit `--carry-tests`.
- `node_modules`, `.venv`, `venv` or `vendor` is ignored by Git, so the base does not have it (pass `--link-dir DIR` to
  symlink it into the base checkout; otherwise bprove warns).
- The base ended with 126 or 127: a program was missing there (bprove warns).
- The command names a file of the head by its full path (bprove warns).
- The base has Git LFS pointers or empty submodules (bprove warns).

Read the end of the base output before you trust a proof. Both sides run at once, so a command that needs a fixed port or
database has to choose another one for each side: it sees `BPROVE_SIDE=base` or `BPROVE_SIDE=head`.

## Verdicts and exit codes

| Verdict | Exit | Meaning |
|---|---|---|
| `PROVEN_RED_TO_GREEN` | 0 | Red on the base, green on the head. |
| `PROVEN_STILL_GREEN` | 0 | Green on both sides, with `--expect-base-pass`. |
| `BASE_ALREADY_GREEN` | 1 | Green on the base too: the command does not show the fix. |
| `BASE_FAILED` | 1 | Red on the base, with `--expect-base-pass`. |
| `HEAD_FAILED` | 1 | Red on the head. |
| `UNPROVEN_MISSING_ON_BASE` | 1 | Red on the base, green on the head, but a test/fixture file is missing on `--base` or pytest collected zero tests (pass `--carry-tests`). |
| `TIMEOUT` | 124 | A run did not end in time. This counts before all others. |
| none | 2 | A wrong flag, no command behind `--`, a `--base` that names no commit, an unfinished merge, a folder that the base does not have, or a command that does not start. |

Ctrl-C ends with 130, SIGTERM with 143 and SIGHUP with 129, after the cleanup.

## Options

| Option | Meaning |
|---|---|
| `--base REF` | The commit without the fix. |
| `--repo DIR` | Run in this folder, and in the same folder of the base. Default: the current one. |
| `--timeout DUR` | For each run of the command: `500ms`, `90s`, `10m`, `1h`. Default: `10m`, at most `24h`. |
| `--repeat N` | 1 to 50 runs on each side. Every one has to agree, and a side stops at the first that does not. |
| `--no-cow-pool` | Build the base from Git, and keep no copy for the next proof. |
| `--expect-base-pass` | Both sides have to pass. |
| `--carry-tests PATH` | Copy new or edited test files/dirs from head into the base (repeatable or comma-separated). |
| `--link-dir DIR` | Symlink a heavy ignored dependency directory (e.g. `node_modules`, `.venv`) into the base (repeatable). |
| `--json` | One JSON receipt. |
| `--handle` | One sealed `bsafe` envelope of kind `prove`. It wins over `--json`. |
| `--keep-base-on-fail` | Leave the base there when the proof fails, and say where. You remove it. |

No shell runs the command. A program such as `./test.sh` is the one of each side.

## The base

bprove asks Git in its own process and starts no git. It writes the files of the commit from many threads into a private folder,
`$TMPDIR/bprove-pool-<uid>`, which it uses only when it belongs to you and is closed to others. A copy stays in the pool for a
day, for at most 8 commits. The next proof clones that copy, which shares its blocks on APFS, Btrfs and XFS, and is a plain copy
elsewhere.

The base has a Git folder of its own: a shallow repository with that one commit. `git status` is clean in it, and `bgit` and the
tools built on it work. Older history, branches and tags are not there.

bprove writes nothing into your repository. Your command does what it does: it runs in your real checkout on the head side. When
the checkout changed during the run, the receipt has `head_tree_stable: false` and a warning.

Each run of the command has a process group of its own, which ends with it. A process that leaves its group, as a daemon does
with `setsid`, is out of reach. The base goes before bprove ends, also after a failure, a timeout or a signal. After a crash or
`kill -9` the next proof removes it, but nothing stops the commands that still run then.

## The receipt

`--json` prints `verdict`, `ok`, `exit_code`, `command`, `folder`, `repo_hash`, `base_ref`, `base_sha`, `base_tree`, `head_sha`,
`head_tree_hash`, `head_tree_stable`, `base_exit`, `base_runs`, `head_exit`, `head_runs`, `repeat`, `timed_out`, `setup_ms`,
`base_ms`, `head_ms`, `total_ms`, `overhead_ms`, `cache_state`, `cow_method`, `base_files`, `base_excerpt`, `head_excerpt`,
`kept_base` and `warnings`. An exit of -1 means that the run was stopped. `overhead_ms` is `total_ms` without the longer side.

`head_tree_hash` is the `reviewed_tree_hash` of `bprep` for the same checkout. Files that the `bsafe` fence protects, and files
over 64 MiB, stand in it with their size and time.

The excerpts are the last 24 lines of a red side. Base checkout paths are replaced with `<base>`, head checkout paths with
`<repo>`, `$HOME` with `~`, and secrets or other personal home paths that `bsafe` knows are scrubbed from excerpts, warnings,
and the recorded command. The name of a handle comes from both commits, the tree of the head and the verdict.

bprove writes one `btelemetry` event per run, without paths and without the command. `BLOODTOOLS_TELEMETRY=0` turns that off.

## Speed

What bprove itself takes, on an Apple silicon Mac, cleanup included:

| Files in the base | First proof | Next proofs |
|---|---|---|
| 85 | 32 ms | 7 ms |
| 400 | 115 ms | 61 ms |
| 4,200 | 580 ms | 200 ms |
| 4,900 | 910 ms | 310 ms |
| 15,900 | 2,100 ms | 780 ms |

Above about 5,000 files the first proof takes more than a second. Most of that is the disk making and removing files.

## Build and verify

Unit tests (`34` passing in `bprove`), torture suite (`20/20`), hazard scan, and lint:

```sh
blood check && blood lint
BLOOD_NO_VERDICT_CACHE=1 blood test
blood build --release -o ./bprove
./bprove torture-check --all
bsynth scan --repo . --json
blint check --repo . --pack blood --json
blint check --repo . --pack docs --json
```

MIT licensed, see `LICENSE` at the top of bloodtools.
