# bprove development

Run `blood guide`, `blood guide std` and `blood guide ffi` before you edit, and read `skills/blood-engineering/SKILL.md` at the
top of bloodtools. Everything here is Blood 0.0.30, tests too.

## Files

| File | What it does |
|---|---|
| `src/main.blood` | The program: signals, telemetry, exit codes, and the only `provide { std.sys.Host }` outside tests |
| `src/options.blood` | Flags and help |
| `src/model.blood` | Verdicts, `decide`, and the receipt |
| `src/survey.blood` | What bgit knows about the head and the base |
| `src/tree_hash.blood` | The name of the tree. `bprep/src/tree_hash.blood` is the same file |
| `src/desk.blood` | The private folder, the lock of a run, cleanup, and the sweep after a crash |
| `src/checkout.blood` | The base: from the pool, or from the objects of Git |
| `src/pack.blood` | The Git folder of the base |
| `src/race.blood` | Runs the command, ends its process group, cuts the excerpt |
| `src/prove.blood` | One proof from start to end, and its warnings |
| `src/report.blood` | Text and handle |
| `src/fixture.blood`, `src/torture.blood` | `torture-check` and its repositories |

## Rules

- Start no program but the command of the user. `torture-check` also starts bprove itself.
- Write nothing into the repository of the user. The check `open_edits` compares every byte of it.
- Take the lock before the folder of a run, and remove the lock file last. A folder without a lock file is a base that was to stay.
- A base with a flaw (names that the disk confuses, LFS pointers) does not go into the pool.
- The pool drops links. `write_links` makes them after each checkout.
- The Git folder of the base must hold its own objects. bgit refuses alternates outside of a repository.
- Raise `LAYOUT` in `src/checkout.blood` when the base is built in another way.
- Missing command-referenced files on `--base` fail closed with `UNPROVEN_MISSING_ON_BASE` (exit 1) and advise `--carry-tests`. Other reasons for a doubtful red get a warning in `doubts`, a check in `doubtful_reds` and a line in the README.
- Change `src/tree_hash.blood` in both packages at once. Both tests hold it to the same value, which `shasum` made.
- Keep functions at 450 lines or less, and put test secrets together at run time.
- Update [README.md](README.md) in the same commit when a flag, a field, a verdict or a limit changes.

Before a commit, run the commands under "Build and verify" in the README and remove the binary `./bprove`.
