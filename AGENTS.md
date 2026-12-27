# AGENTS.md — `bloodtools`

## Rule #1 — ALWAYS Run `blood guide` First
Before writing or editing Blood code, run:
- `blood guide` (core syntax, 5 laws, workflow)
- `blood guide std` (typed stdlib signatures)
- `blood guide packages`, `blood guide ffi`, `blood guide list` (all 16 compiler topics)

Never guess Rust, Zig, or Go syntax.

## Engineering Skill & Field Guide
Read [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md) and [BLOOD_FIELD_GUIDE.md](BLOOD_FIELD_GUIDE.md) for the full Blood `0.0.25` laws (204k+ tracked Blood LOC across the 9 suite tools + hub; 436k+ including `bpython`) and shipping gate.

## Blood `0.0.25` Hard Laws
- Keep new or edited functions `<= 450` lines (`<= 350` lines in `sitegen/`) with minimal `needs` (legacy functions and `src/gen/` exempt; mechanically enforced in `btest`'s torture suite; prevents cold `--release` OOM).
- Keep `provide { std.sys.Host }` strictly in `main.blood` and `test` blocks — never inside exported library functions.
- Run `blood check && blood lint && blood test` (`0` lint findings) in every modified Blood package (`cli/` and `sitegen/`).

## Dogfood Local `bloodtools` (Already on `PATH`)
- `bbrain index --db /tmp/bloodtools.bbrain.db --repo . --json` then `bbrain query --db /tmp/bloodtools.bbrain.db "<symbol or concept>" --json` for `< 5 ms` navigation
- `bcomp run --boundary tool-result -- blood test` to compress verbose test/build logs without dropping failures
- `bsynth scan --repo . --json` for `< 100 ms` race/lock/crash hazard checks before commit
- `bdiff-live claim-check --files <paths> --repo . --json` when checking parallel worktrees
- `bview check http://127.0.0.1:8787/ --viewports desktop,iphone15 --a11y --json` (and `/docs/`) for visual + WCAG 2.1 A11y audits
- `bloodtools doctor` to verify toolchain and installed suite health

## Repo-Specific Notes (`bloodtools`)
- Contains two standalone Blood packages: `cli/` (`bloodtools` multi-call hub) and `sitegen/` (pure-Blood static site generator for `docs/index.html` and `docs/docs/index.html`).
- After editing `sitegen/`, rebuild both pages (`cd sitegen && blood build --release -o sitegen && ./sitegen build --out ../docs`) and verify `/` and `/docs/` pass `bview check --viewports desktop,iphone15 --a11y --json` with `0` bugs.
- Never touch `logo/` or `LICENSE`. Stay 100% public-repo safe: zero personal local paths, private IPs, client names, or secrets.
