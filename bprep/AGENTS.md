# bprep development

Run `blood guide` and `blood guide std` before you edit, and read
`skills/blood-engineering/SKILL.md` at the top of bloodtools. Everything here is Blood 0.0.28, tests too.

## Files

| File | What it does |
|---|---|
| `src/main.blood` | The program: telemetry, exit codes, and the only `provide { std.sys.Host }` outside tests |
| `src/options.blood` | Flags and help |
| `src/scope.blood` | Which files to look at, and the rules about the change as a whole |
| `src/run.blood` | Reads each file once, runs the rules in parallel, builds the receipt |
| `src/tree_hash.blood` | The name of the tree. `bprove/src/tree_hash.blood` is the same file |
| `src/lex.blood` | Tells code from strings and comments |
| `src/secrets.blood`, `src/text_rules.blood` | Rules for every file |
| `src/blood_rules.blood`, `src/stack_rules.blood` | Rules for Blood, and for Python, TypeScript and SQL |
| `src/shared.blood` | Linked worktrees and the index of `bbrain`, both only read |
| `src/report.blood` | Text and handle |
| `src/fixture.blood`, `src/torture.blood` | `torture-check` and its repositories |

## Rules

- Start no program in a preflight. Only `torture-check` starts one: bprep itself.
- Read a file once. Rules get its bytes and never open it again.
- Never read a file that the `bsafe` fence protects. Never put what was found into a message, only its kind.
- A new rule needs a case that sets it off and a close one that does not, in `src/bprep_tests.blood` or `src/torture.blood`.
- Put test secrets and home folders together at run time, as `src/fixture.blood` does. bprep must pass on its own sources.
- Change `src/tree_hash.blood` in both packages at once. Both tests hold it to the same value, which `shasum` made.
- `COMMON_HOMES` in `src/secrets.blood` never gets a given name. The README lists every name in it; change both at once.
- Keep functions at 450 lines or less.
- Do not give scripts to `bsafe.index.extract_file_facts`: in bsafe 0.4.0 it never returns from `export { B as default }`
  inside a namespace. The check `text_integrity` holds bprep to that.
- Update [README.md](README.md) in the same commit when a rule, a flag or a field changes.

Before a commit, run the commands under "Build and verify" in the README and remove the binary `./bprep`.
