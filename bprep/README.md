# bprep 0.1.0

One check before you commit, push or hand over a change. bprep looks at the files that differ from HEAD, reads each one
once, runs all rules side by side in one process, and gives one answer. It starts no other program: no git, no linter.

```sh
bprep                                  # staged, unstaged and untracked files
bprep --base main --json               # also what this branch changed since it left main
bprep --tier edit --files src/app.py   # one file, right after an edit
bprep --tier commit --all-files        # every tracked and untracked non-ignored file at commit tier
bprep --tier release --strict          # every tracked file, and warnings fail too
```

```text
bprep FAILED: commit tier, 3 files checked, 1 error, 1 warning, 4.2 ms, tree 9f2c...
src/jobs.py
  41: error sql_unguarded_status: UPDATE sets status without checking the old one; ... [in finish_job]
  12: warning trailing_space: 2 lines with blanks at the end, from this one on
```

## Exit codes

| Code | Meaning |
|---|---|
| 0 | No errors. With `--strict` also no warnings. |
| 1 | At least one error, or a warning with `--strict`. |
| 2 | A wrong flag, a `--base` that names no commit, a `--files` path that is not there, or no Git repository. |

## Options

| Option | Meaning |
|---|---|
| `--repo DIR` | A folder in the repository. Default: the current one. |
| `--base REF` | Also check what this branch changed since it left REF. |
| `--tier edit\|commit\|release` | How much to check. Default: `commit`. |
| `--files A,B` | Only these files, from the top of the repository. May be repeated. |
| `--all-files` | Check all tracked and untracked non-ignored files instead of only changed files (cannot be combined with `--files`). |
| `--json` | One JSON receipt. |
| `--handle` | One sealed `bsafe` envelope of kind `prep`. It wins over `--json`. |
| `--strict` | Warnings fail too. |
| `--quiet` | Findings only, and nothing when there are none. |

## What each tier checks

`edit`:

| Rule | Severity |
|---|---|
| `secret_token`: the shape of a credential that `bsafe` knows | error |
| `secret_value`: a secret name with a literal value | error |
| `fenced_file_staged`, `fenced_file_tracked`: a settings or key file is staged or in the repository | error |
| `fenced_file_visible`: such a file is not ignored | warning |
| `personal_path`: a path in somebody's home folder (a warning in web sources, where `/home` can be a page) | error |
| `conflict_marker`, `unmerged_path` | error |
| `nul_byte`, `broken_utf8` in a source file | error |
| `trailing_space` | warning |
| `blood_fn_lines`: more than 450 lines warn, more than 500 fail | both |
| `blood_host_leak`: `std.sys.Host` provided outside `main` and tests | error |
| `blood_silent_catch`: a wildcard arm that drops the failure | error |
| `blood_write_in_loop`: a write that waits for the disk in every turn | warning |
| `vacuous_assert`: `assert True`, `expect(true).toBe(true)` and the like | error |
| `sql_unguarded_status`: `UPDATE .. SET status` that does not check the old status or a version | error |
| `sleep_in_test`: `time.sleep` in a test | error |
| `not_checked`: a file over 64 MiB, or one that could not be read | warning |

`commit` adds:

| Rule | Severity |
|---|---|
| `worktree_overlap`: another linked worktree changes the same file | warning |
| `staged_drift`: the file is staged and was edited again | warning |
| `protected_file`: `LICENSE` or something in `logo/` changes | warning |
| `package_version`: the version in `package.blood` goes back (warning) or is no `1.2.3` (error) | both |
| `dead_link`: a local Markdown link to a file that is not there | error |

`release` adds the rules for secrets, personal paths, conflict markers, broken text and Blood limits in every tracked file,
and `dirty_tree` (error) when something differs from HEAD.

`personal_path` lets these folder names pass, in small or capital letters, and no others:

- Stand-ins: `name`, `user`, `username`, `you`, `yourname`, `your_name`, `your-name`, `your_user`, `your-user`, `me`, `someone`,
  `somebody`, `person`, `example`, `placeholder`, `demo`, `test`, `tester`, `foo`, `bar`, a single letter, and whatever does not
  begin like a name, such as `<user>`, `<name>` or `$USER`.
- Accounts of systems and build machines: `runner`, `ubuntu`, `debian`, `vscode`, `node`, `app`, `circleci`, `linuxbrew`,
  `shared`, `dev`, `root`, `admin`.

Given names always count, also those that examples like to use, such as Alice and Bob. Write `<user>` in their place.

The rules read text and tokens, not a syntax tree, and strings and comments do not set off rules about code. They can miss a
case. They are no replacement for a compiler, a linter or the tests.

## The receipt

`--json` prints `version`, `tier`, `ok`, `repo_hash`, `head_sha`, `reviewed_tree_hash`, `files_checked`, `findings_count`,
`errors_count`, `warnings_count`, `elapsed_ms`, `checks_run` and `findings`, and also `tool`, `strict`, `base_ref`, `base_sha`,
`branch`, `files_skipped`, `cache_state` and `notes`. A finding has `rule`, `severity`, `path`, `line` (0: the file as a whole),
`symbol` and `message`. A message says what kind of thing was found and never shows it.

`reviewed_tree_hash` is a SHA-256 over HEAD and the state of every path that differs from it. `bprove` gives the same value as
`head_tree_hash`, so a preflight and a proof can be matched. It covers all open edits, also with `--files`. Two kinds of files
stand in it with their size and time in place of their content: files that the `bsafe` fence protects, which bprep never reads,
and files over 64 MiB.

`cache_state` is `warm` when `bbrain` has indexed exactly this commit in `<git folder>/blood-index/v1`. bprep only reads that
index, to name the function around a finding. In JavaScript, TypeScript and the other languages with C-like comments it names
one only from the index.

bprep writes one `btelemetry` event per run, without paths. `BLOODTOOLS_TELEMETRY=0` turns that off, and
`BLOODTOOLS_TRACE_ID` ties it, and the handle, to a larger run.

## Speed

`bprep torture-check --all` measures 100 changed files, with the start of the program. On an Apple silicon Mac the first run
takes about 7 ms and the next ones 6 ms. The limit of the check is 1 second. Time grows with the bytes to read: 42,000
untracked files of a `node_modules` folder that nobody ignored take about 4 seconds.

## Build and verify

Unit tests (`20` passing in `bprep`), torture suite (`18/18`), hazard scan, and lint:

```sh
blood check && blood lint
BLOOD_NO_VERDICT_CACHE=1 blood test
blood build --release -o ./bprep
./bprep torture-check --all
bsynth scan --repo . --json
blint check --repo . --pack blood --json
blint check --repo . --pack docs --json
```

MIT licensed, see `LICENSE` at the top of bloodtools.
