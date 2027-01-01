# Blood upgrade playbook

First written for the bloodtools v0.6.0 upgrade to Blood 0.0.26: 18 CLIs and two shared libraries in 20 repositories. Current bloodtools runs on Blood 0.0.30, and the [skill](../SKILL.md) has the steps for that version. `bloodtools upgrade-check --boat` tests all 24 repositories on Linux after such an upgrade.

Use `bloodtools guide` in any directory for 20 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
`bproxy 1.1.1` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.1.1` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

`bguard v3.4.0` checks commands across seven providers. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.

Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.

Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks.

## Start with the installed compiler

Run `blood --version` and the [skill's guide commands](../SKILL.md). Read `blood guide upgrading` and the toolchain's migration notes. In a pinned package, preview `blood rewrite --to VERSION` before using `--apply`. For an unpinned package, also supply `--from` with the previous version. Use `blood pkg lock` after manifest changes and `blood pkg fetch` to verify locked content. Review both files before committing.

## Declare each direct import (#8925)

[bcode](https://github.com/vilmerfrost/bcode/commit/c722efe26f10076927ed7a9ba1d2e08f793da433) imports bsafe even though bgit already depends on it. It now declares bsafe in `deps` and removes the grant via bgit. [bview](https://github.com/vilmerfrost/bview/commit/7802e44347f1d360c53303ff6b8d2fc315d7a999) uses both packages below directly.

```blood
deps: [
    Dep { name: "tls.io", source: .Blood, caps: [.Fs, .Net] }
    Dep { name: "tls", source: .Blood, caps: [.Fs] }
]
```

A direct dependency gets its capabilities from its own `Dep`. Keep grants for remaining transitive targets that need access.

## Unwrap scalar views once (#9371)

The signature remains `get_view(K) -> Option<view V>`. A pattern, `??` or `?` peels a scalar view. For `i64`, `u64`, `f64` or `f32`, remove the extra `.to_owned()`. In [bbrain](https://github.com/vilmerfrost/bbrain/commit/c737c069965e910fe87b3f908ad0148df0ebf2f2), the accumulator is a `Map<str, f32>`.

```blood
let prev = match acc.get_view(name) {
    .Some(v) => v,
    .None => 0.0f32,
}
acc.insert(name.clone(), prev + w)
```

Check non-scalar views separately. Borrowed strings can still require an owned copy.

## Propagate errors from a consuming loop

[btest](https://github.com/vilmerfrost/btest/commit/c4979a4848e29ac101d66db477a6f65770a89736) moved two fallible bodies out of `@inline std.Vec.drain_with` callbacks. Use `for item in move outcomes { process(move item)? }` when the enclosing function must return on failure. Check the first failure, a failure after successful items, and the empty vector. Keep cleanup for linear resources on every exit.

Use `bloodtools guide --for-task test|edit|blood|pr|preflight|prove|all` with one task and optional `--json`. Start with the relevant card. Use `bloodtools facts --json` or `bloodtools doctor --harness` for the 23 version and health checks, pin alignment, active links, bpython capabilities, standard library imports and CLI/MCP contracts. Both accept `--pin FILE` and check `./config/bloodtools-pin.json` by default.

Keep new and edited functions at 450 lines or fewer. Only btest’s own top-level functions have a mechanical 500-line check. Use `bsafe.fixture.write_fixture_text`, `write_fixture_bytes` or `write_fixture_tree` for disposable test data. These helpers skip fsync. Keep durable writes for production data. Run `blint check --repo . --pack blood` from the package. Compiler advice counts as a finding even when `blood lint` exits 0.

Use `bloodtools stats --since 24h --until 5m --by-provider --by-session --by-day --by-outcome` for one inclusive window. With btelemetry 0.4.0, unrestricted groups reconcile to totals. `--top N` limits displayed rows and keeps the newest UTC days. Check routing with `bloodtools shim explain -- git status`. Set `BLOODTOOLS_SHIM_RECEIPT=1` for one JSON line on stderr with the predicted engine, actual engine and a fixed reason.
