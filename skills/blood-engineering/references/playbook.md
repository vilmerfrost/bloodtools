# Blood 0.0.26 upgrade playbook

The bloodtools v0.6.0 upgrade covered 18 CLIs and two shared libraries in 20 repositories. The suite passed 395/395 torture checks and btest caught 50/50 mutations.

Use `bloodtools guide` in any directory for 20 command examples. Add `--json` for structured output. `bloodtools doctor` checks `./config/bloodtools-pin.json` when present. Use `--pin FILE` to select another pin. A mismatch prints the sync command without installing anything.
`bproxy 1.0.1` records HTTP/SSE and MCP stdio, breaks loops, replays calls and exports quota snapshots. Try `bproxy mcp --log calls.jsonl -- bcode mcp`. `bsandbox 1.0.2` runs commands under macOS Seatbelt or Linux Landlock and seccomp. Try `bsandbox run --no-net -- /usr/bin/true`.

`bguard v3.2.5` passed `109/109` tests and `79/79` torture checks. Its **Zero-Friction Hard-Denylist** allows valid commands by default across all seven providers. Shell comments, globs, loops, inline environment variables, command substitutions and ordinary `gh pr merge` calls pass. The host must still require user approval for merges.

Group A blocks secrets through `bsafe.fence`, forced or deleting Git pushes, `gh pr merge --admin`, `gh auth`, `gh secret`, `gh ssh-key`, `gh gpg-key` and catastrophic filesystem operations. Explicit policy denials and deferrals still block calls.

Repeat `--policy-dir` to load trusted global rules before project rules. Pair `match_exec` with `allow_secret_globs` in an allow rule to pass a specific key path to one trusted script. The exception excludes readers, shells, redirects, file events, symlinks and hardlinks.

## Start with the installed compiler

Run `blood --version` and the [skill's guide commands](../SKILL.md). Read `blood guide upgrading` and the toolchain's migration notes. In a pinned package, preview `blood rewrite --to 0.0.26` before using `--apply`. For an unpinned package, also supply `--from` with the previous version. Use `blood pkg lock` after manifest changes and `blood pkg fetch` to verify locked content. Review both files before committing.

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
