# CLAUDE.md — `bloodtools`

1. **Rule #1 (`blood guide` first):** Run `blood guide`, `blood guide std`, `blood guide packages`, `blood guide ffi`, and `blood guide list` BEFORE writing Blood code. Never guess Rust or Zig syntax.
2. **Read repo conventions:** Follow [AGENTS.md](AGENTS.md) and [skills/blood-engineering/SKILL.md](skills/blood-engineering/SKILL.md).
3. **Dogfood local `bloodtools` on `PATH`:** Actively use `bbrain` (run `bbrain index` first; expands `~/` via `$HOME`), `bcomp run -- ...` (compresses by default even in non-TTY shells; `--raw`/`--verbatim` for raw; `--boundary tool-result` still supported), `bsynth scan --repo . --json`, `bdiff-live`, `bview check`, and `bloodtools doctor` while developing and verifying.
4. **Blood `0.0.25` laws:** Keep new or edited functions `<= 450` lines (`<= 350` in `sitegen/`) with minimal `needs` (convention; only `btest`'s torture suite checks it mechanically, at `<= 500` lines for `fn`/`pub fn` in its own top-level files); keep `provide { std.sys.Host }` in `main.blood` and tests only.
5. **Shipping gate:** Pass `blood check && blood lint && blood test` (`0` lint findings) in `cli/` and `sitegen/`, rebuild `docs/index.html` + `docs/docs/index.html`, confirm `bview check` finds `0` visual/A11y bugs on `/` and `/docs/`, keep zero PII/private paths, and never touch `logo/` or `LICENSE`.
