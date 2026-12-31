#!/bin/sh
# Build the hub first. Needs git, rg, jq, grep, python3 with pytest, and the suite on PATH: bgit 2.8.0, bcode, btest 2.0.0,
# bjq 1.3.0 and bpython 0.2.0 with its library.
# Compares every shim call with the real tool, in a temporary directory. Nothing outside it changes.
set -eu
tmp=
parity=
cleanup() {
  trap '' INT TERM
  trap - EXIT
  if [ -n "$parity" ]; then
    kill -TERM -- "-$parity" 2> /dev/null || kill -TERM "$parity" 2> /dev/null || true
    if command -v pkill > /dev/null 2>&1; then
      pkill -TERM -P "$parity" 2> /dev/null || true
    fi
    wait "$parity" 2> /dev/null || true
  fi
  if [ -n "$tmp" ]; then
    rm -rf "$tmp" 2> /dev/null || { sleep 0.1 2> /dev/null || sleep 1; rm -rf "$tmp"; }
  fi
}
trap cleanup EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM
cd "$(dirname "$0")"
tmp_root=${TMPDIR:-/tmp}
tmp=$(cd "$(mktemp -d "${tmp_root%/}/btools-e2e.XXXXXX")" && pwd -P)
mkdir "$tmp/bin" "$tmp/real" "$tmp/home" "$tmp/parity-tmp"
cp "${BLOODTOOLS_BIN:-./bloodtools}" "$tmp/bin/bloodtools"
# The matrix of grep, rg and git calls runs beside the checks below. Their results come at the end.
set -m 2> /dev/null || true
TMPDIR="$tmp/parity-tmp" BLOODTOOLS_BIN="$tmp/bin/bloodtools" ./shims_parity.sh > "$tmp/parity" 2>&1 &
parity=$!
set +m 2> /dev/null || true
log="$tmp/log"
# Each tool runs behind a script that notes its name, so the log shows the route.
note() { printf '#!/bin/sh\necho %s >> "%s"\nexec "%s" "$@"\n' "$1" "$log" "$3" > "$2/$1"; chmod +x "$2/$1"; }
for t in bgit bcode btest bjq bpython; do note "$t" "$tmp/bin" "$(command -v "$t")"; done
# The hub looks for the library of bpython beside the program, and here that is the script above.
bpython_dir=$(cd "$(dirname "$(command -v bpython)")" && pwd -P)
mkdir -p "$tmp/share/bloodtools"; ln -s "$bpython_dir/../share/bloodtools/bpython" "$tmp/share/bloodtools/bpython"
# A route of its own: grep and rg read files and pipes inside the shim, so no program notes anything.
shim=
python_bin=$(command -v python3)
grep_bin=$(command -v grep)
for t in git rg jq; do note "$t" "$tmp/real" "$(command -v "$t")"; done
printf '#!/bin/sh\necho pytest >> "%s"\necho "pytest got $*"\ncase "$*" in *boom*) exit 5 ;; *term*) kill -TERM $$ ;; esac\n' "$log" > "$tmp/real/pytest"
chmod +x "$tmp/real/pytest"
hub="$tmp/bin/bloodtools"
shims="$tmp/shims"
unset BLOODTOOLS_SHIM_RECEIPT PYTHONPATH PYTHONHOME PYTHONSTARTUP VIRTUAL_ENV CONDA_PREFIX BLOODTOOLS_SHIM_BPYTHON BLOODTOOLS_SHIM_PYTHON BLOODTOOLS_SHIM_GREP BLOODTOOLS_SHIM_GREP_DIRS GREP_OPTIONS BJQ_OFF BLOODTOOLS_SHIM_JQ BLOODTOOLS_NO_TELEMETRY PYTEST_ADDOPTS BLOODTOOLS_SHIMS_OFF BGIT_OFF BLOODTOOLS_SHIM_GIT BTEST_OFF BCODE_OFF BLOODTOOLS_SHIM_DEPTH BLOODTOOLS_SHIM_GIT_COMMIT BLOODTOOLS_SHIM_RG_DIRS RIPGREP_CONFIG_PATH \
  BLOODTOOLS_TELEMETRY_MODEL BLOODTOOLS_TELEMETRY_ACCOUNT BLOODTOOLS_TELEMETRY_PROVIDER BLOODTOOLS_TELEMETRY_SESSION BLOODTOOLS_TELEMETRY_WORKTREE || true
for v in $(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
export HOME="$tmp/home" BLOODTOOLS_TELEMETRY=0 LC_ALL=C TMPDIR="$tmp"
unset XDG_CONFIG_HOME || true
plain="$tmp/real:/usr/bin:/bin"
export PATH="$plain"
checks=0
die() { echo "FAIL $*" >&2; exit 1; }
ok() { checks=$((checks + 1)); }
route() { tail -1 "$log" 2>/dev/null || true; }

# same ROUTE TOOL ARGS...: equal stdout, stderr and exit status, and the last tool that ran is ROUTE.
same() {
  want=$1; shift
  a=0; "$@" > "$tmp/a.out" 2> "$tmp/a.err" < /dev/null || a=$?
  : > "$log"
  b=0; PATH="$shims:$plain" "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || b=$?
  [ "$a" = "$b" ] || { cat "$tmp/b.err" >&2; die "$*: exit $b, expected $a"; }
  diff "$tmp/a.out" "$tmp/b.out" >&2 || die "$*: stdout differs"
  diff "$tmp/a.err" "$tmp/b.err" >&2 || die "$*: stderr differs"
  [ "$(route)" = "$want" ] || die "$*: went to $(route), expected $want"
  ok
}

# Commands.
"$hub" shims status --dir "$shims" --json | grep -q '"on_path":false'; ok
"$hub" shims enable --dir "$shims" --tools rg --json | grep -q '"linked":\["rg"\]'; ok
[ ! -e "$shims/git" ] || die "--tools rg linked git"; ok
"$hub" shims enable --dir "$shims" | grep -Fqx "export PATH=\"$shims:\$PATH\""; ok
[ "$(readlink "$shims/git")" = "$hub" ] || die "git is not a link to the hub"; ok
"$hub" shims enable --dir "$shims" --json | grep -q '"kept":\["git","pytest","rg","jq","grep","python3"\]'; ok
PATH="$shims:$plain" "$hub" shims status --dir "$shims" --json > "$tmp/state"
jq -e '.active_links==6 and .installed_links==6' "$tmp/state" >/dev/null || die "active link summary"
PATH="$shims:$plain" "$hub" shims enable --dir "$shims" | grep -q 'already first on PATH'; ok
BGIT_OFF=1 "$hub" shims status --dir "$shims" --json | jq -e '.shims[0].off_by=="BGIT_OFF"' >/dev/null; ok
grep -q '"on_path":true,"ahead_of_usr_bin":true' "$tmp/state"; ok
grep -Fq "\"real_path\":\"$tmp/real/git\"" "$tmp/state"; ok
grep -Fq "\"blood_path\":\"$tmp/bin/bgit\"" "$tmp/state"; ok
PATH="$plain:$shims" "$hub" shims status --dir "$shims" --json | grep -q '"ahead_of_usr_bin":false'; ok
for bad in '--bogus' '--dir' '--tools=git'; do
  code=0; "$hub" shims enable "$bad" 2> "$tmp/err" || code=$?
  [ "$code" = 2 ] && grep -Fq -e "${bad%%=*}" "$tmp/err" || die "shims enable $bad: exit $code"; ok
done
mkdir "$tmp/full"; echo mine > "$tmp/full/rg"
code=0; "$hub" shims enable --dir "$tmp/full" 2> "$tmp/err" || code=$?
[ "$code" = 1 ] && [ ! -e "$tmp/full/git" ] && [ "$(cat "$tmp/full/rg")" = mine ] || die "enable touched a foreign file"; ok
code=0; "$hub" shims enable --dir "$tmp/bin" 2> /dev/null || code=$?
[ "$code" = 2 ] || die "enable accepted the directory of the hub"; ok
echo "PASS enable, status and refusals"

# git init. Use the same path twice so the notices have to match byte for byte.
cd "$tmp"
git config --global init.defaultBranch main
fresh_init() {
  want=$1; shift
  mkdir init-case
  git -C init-case init "$@" > a.out 2> a.err
  git -C init-case symbolic-ref HEAD > a.head
  rm -rf init-case; mkdir init-case; : > "$log"
  PATH="$shims:$plain" git -C init-case init "$@" > b.out 2> b.err
  [ "$(route)" = "$want" ] || die "init $*: went to $(route)"
  git -C init-case symbolic-ref HEAD > b.head
  for stream in out err head; do diff "a.$stream" "b.$stream" || die "init $*: $stream"; done
  rm -rf init-case; ok
}
fresh_init bgit
fresh_init bgit -q -b trunk
fresh_init bgit --bare
mkdir templates; echo custom > templates/description
fresh_init git --template="$tmp/templates"
git config --global init.templateDir "$tmp/templates"
fresh_init git
[ "$(head -1 "$log")" = bgit ] || die "init.templateDir did not retry"
git config --global --unset init.templateDir
export GIT_DIR="$tmp/init-case/custom"
fresh_init git -q
unset GIT_DIR
git config --global --unset init.defaultBranch
fresh_init git
fresh_init git --bare
# The Git of Apple has a setting of its own for the first branch, so a quiet init belongs to Git as well.
fresh_init git -q
fresh_init bgit -q -b main
fresh_init bgit -b main
PATH="$shims:$plain" git init --quiet --initial-branch main stage
[ "$(route)" = bgit ] || die "git init DIR"; ok
same bgit git -C stage init
same bgit git -C stage init -b ignored
same bgit git -C stage rev-parse HEAD
[ "$b" = 128 ] || die "unborn HEAD"
same bgit git -C stage rev-parse --verify -q HEAD
[ "$b" = 1 ] || die "quiet verification"
same git git -c init.defaultBranch=main -C stage init
# An older bgit rejects both commands without stdout. Only Git's answer escapes.
mv "$tmp/bin/bgit" "$tmp/bgit.kept"
printf '#!/bin/sh\necho bgit >> "%s"\necho unsupported >&2\nexit 2\n' "$log" > "$tmp/bin/bgit"
chmod +x "$tmp/bin/bgit"
same git git -C stage init -q
same git git -C stage rev-parse --git-dir
mv "$tmp/bgit.kept" "$tmp/bin/bgit"
git init -q conversion; : > "$log"
PATH="$shims:$plain" git init --bare conversion/.git > b.out 2> b.err
[ "$(cat "$log")" = "$(printf 'bgit\ngit')" ] && [ ! -s b.err ] && [ "$(git --git-dir=conversion/.git config core.bare)" = true ] || die "bare conversion"
ok
echo "PASS git init"

# Compare the staged paths, modes and object IDs from the same starting index.
cd stage
mkdir sub; echo test > sub/a; echo other > other; git read-tree --empty
stage_same() {
  expect=$1; shift
  index=${GIT_INDEX_FILE:-.git/index}
  cp "$index" "$tmp/base"
  git "$@" > "$tmp/a.out" 2> "$tmp/a.err" < /dev/null
  git ls-files --stage > "$tmp/a.index"
  cp "$tmp/base" "$index"; : > "$log"
  PATH="$shims:$plain" git "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null
  [ "$(route)" = "$expect" ] || die "$*: went to $(route)"
  git ls-files --stage > "$tmp/b.index"
  for stream in out err index; do diff "$tmp/a.$stream" "$tmp/b.$stream" || die "$*: $stream"; done
  ok
}
echo '*.ign' > .gitignore; echo ignored > test.ign
same git git add test.ign
[ "$b" = 1 ] && [ "$(head -1 "$log")" = bgit ] && [ -z "$(git ls-files test.ign)" ] || die "ignored path"
rm test.ign .gitignore
stage_same bgit add other
stage_same bgit -C sub add a
echo new > new; rm other; echo changed >> sub/a
stage_same bgit add -u
stage_same bgit add -A
stage_same git add -p
stage_same git -c core.filemode=false add new
export GIT_INDEX_FILE="$tmp/alternate"; git read-tree --empty
stage_same git add new
unset GIT_INDEX_FILE
echo 'filtered filter=demo' > .gitattributes; echo data > filtered
stage_same git add filtered
# Inert empty fixtures exercise both the name and hard-link fences.
: > dummy.pem; : > linked; ln linked alias
for fenced in dummy.pem linked; do
  for opt in '' -f; do
    : > "$log"; code=0
    PATH="$shims:$plain" git add ${opt:+"$opt"} "$fenced" > "$tmp/out" 2> "$tmp/err" || code=$?
    [ "$code" = 3 ] && [ "$(cat "$log")" = bgit ] && grep -q 'refused:' "$tmp/err" && [ -z "$(git ls-files "$fenced")" ] || die "add $opt bypassed the fence"
    ok
  done
done
echo "PASS git add and fence"

# git status, diff and rev-parse.
repo="$tmp/repo"
git init -q --bare "$tmp/up.git"
git init -q "$repo"; cd "$repo"
git symbolic-ref HEAD refs/heads/main
git config user.name T; git config user.email t@example.com
same git git status
same bgit git branch --show-current
(cd "$tmp/home" && same git git branch --show-current)
same bgit git status --porcelain
echo a > a; echo b > b; mkdir d; echo c > d/c; git add .; git commit -qm one
# A read-only probe can retry even after writing to both streams. Only Git's bytes may escape.
mv "$tmp/bin/bgit" "$tmp/bgit.kept"
printf '#!/bin/sh\necho bgit >> "%s"\necho LEAKED_STDOUT\necho LEAKED_STDERR >&2\nexit 4\n' "$log" > "$tmp/bin/bgit"
chmod +x "$tmp/bin/bgit"
same git git rev-parse HEAD
[ "$b" = 0 ] && [ "$(cat "$log")" = "$(printf 'bgit\ngit')" ] || die "rev-parse did not retry after partial output"
# Receipts contain only constant labels, even if a probe wrote both streams.
for verb in 'diff --stat' 'show HEAD' 'config --get user.name'; do
  # shellcheck disable=SC2086
  same git git $verb
done
BLOODTOOLS_SHIM_RECEIPT=1 PATH="$shims:$plain" git rev-parse HEAD > "$tmp/answer" 2> "$tmp/receipt"
git rev-parse HEAD > "$tmp/expected"
cmp "$tmp/answer" "$tmp/expected"
jq -es 'length==1 and .[0]=={shim:"git",predicted:"bgit",actual:"stock",reason:"retry"}' "$tmp/receipt" >/dev/null || die "probe receipt"
mv "$tmp/bgit.kept" "$tmp/bin/bgit"
BLOODTOOLS_SHIM_RECEIPT=1 PATH="$shims:$plain" git branch --show-current > "$tmp/answer" 2> "$tmp/receipt"
jq -es 'length==1 and .[0]=={shim:"git",predicted:"bgit",actual:"bgit",reason:"exact"}' "$tmp/receipt" >/dev/null || die "native receipt"
BLOODTOOLS_SHIM_RECEIPT=1 PATH="$shims:$plain" git log --grep=PRIVATE > "$tmp/answer" 2> "$tmp/receipt"
jq -es 'length==1 and .[0]=={shim:"git",predicted:"stock",actual:"stock",reason:"flags"}' "$tmp/receipt" >/dev/null || die "stock receipt"
ok
same bgit git status
git remote add origin "$tmp/up.git"; git push -q -u origin main
same bgit git status
echo 2 >> a; git add a; git commit -qm two
same bgit git status
echo 3 >> a; git add a; git commit -qm three
same bgit git status
same bgit git --no-pager -C "$repo" -C d rev-parse --show-prefix --show-cdup --is-inside-git-dir
same bgit git -P -C d rev-parse --path-format=absolute --git-dir --git-path HEAD --git-path index
same bgit git rev-parse --abbrev-ref=loose HEAD
same bgit git rev-parse HEAD:a
same bgit git rev-parse '@{u}'
same bgit git rev-parse '@{upstream}'
same git git rev-parse HEAD~1..HEAD
[ "$(cat "$log")" = git ] || die "range probed bgit"
same bgit git -C "$repo" branch --show-current
git tag main; same bgit git branch --show-current; git tag -d main > /dev/null
same bgit git merge-base HEAD HEAD~1
same bgit git --no-optional-locks -C "$repo" merge-base main origin/main
same bgit git merge-base --is-ancestor HEAD~1 HEAD
same bgit git merge-base --is-ancestor HEAD HEAD~1
[ "$b" = 1 ] || die "is-ancestor"
same bgit git merge-base --all HEAD HEAD
same git git merge-base HEAD nowhere
same git git merge-base HEAD main origin/main
other=$(git commit-tree 'HEAD^{tree}' -m unrelated)
same bgit git merge-base HEAD "$other"
git checkout -q --detach
same bgit git branch --show-current
git checkout -q main
echo 4 >> a; same bgit git status
# Run real terminals through the same links. The stock command owns the
# branch and NUL variants, which may have different colour semantics.
if command -v script >/dev/null; then
  terminal_status() {
    case $(uname -s) in
      Darwin) TERM=xterm script -q /dev/null git status "$@" </dev/null ;;
      Linux) TERM=xterm script -qec "git status $*" /dev/null </dev/null ;;
    esac
  }
  for flags in '--short' '-s -b' '-s -z'; do
    # shellcheck disable=SC2086
    terminal_status $flags > "$tmp/stock-tty"
    : > "$log"
    # shellcheck disable=SC2086
    (PATH="$shims:$plain" terminal_status $flags) > "$tmp/shim-tty"
    cmp "$tmp/stock-tty" "$tmp/shim-tty" || die "terminal $flags"
    want=git; [ "$flags" != --short ] || want=bgit
    [ "$(route)" = "$want" ] || die "terminal route $flags"
    ok
  done
fi
printf '[includeIf "gitdir/i:/other/path/"]\npath = missing\n' > "$HOME/.gitconfig"
same bgit git status
same bgit git diff --name-only
printf '[includeIf "gitdir/i:%s/"]\npath = profile\n' "$repo" >> "$HOME/.gitconfig"
printf '[user]\nname = Example\n' > "$HOME/profile"
(cd "$tmp" && same bgit git -C repo status --porcelain && same bgit git -C repo diff --name-only)
printf '[color]\nui=auto\n[diff]\ntool=demo\n[alias]\nsparse=log --grep=renames\n' >> "$HOME/profile"
same bgit git -C d status --porcelain
same bgit git -C d diff --name-only
same bgit git -C d diff --stat
same bgit git -C d branch --show-current
same bgit git -C d merge-base main origin/main
same bgit git -C d status -s
same git git -C d status
same bgit git --no-optional-locks status
same bgit git --no-optional-locks status -sb
same bgit git --no-optional-locks -C "$repo" rev-parse HEAD
same bgit git -C "$repo" --no-optional-locks diff --stat
same bgit git diff --stat HEAD~1..HEAD
same bgit git diff --stat HEAD~1 HEAD
same bgit git diff --numstat HEAD~1...HEAD -- a
same bgit git diff --name-status HEAD~1..HEAD
same bgit git diff --check
same bgit git show HEAD:a
same bgit git show HEAD
same bgit git show --stat HEAD
same bgit git show --no-patch --format=%s HEAD
git tag -a annotated -m annotated
same git git show annotated
git tag -d annotated >/dev/null
same bgit git diff --stat --cached
same git git diff --stat --cached HEAD~1..HEAD
same git git log --oneline -1
# A setting counts only for the commands that read it.
for section in diff status; do
  printf '[%s]\nrenames = false\n' "$section" > "$HOME/profile"
  same git git -C "$repo" status --porcelain
  same bgit git -C "$repo" status --porcelain --no-renames
  if [ "$section" = diff ]; then want=git; else want=bgit; fi
  same "$want" git --no-optional-locks diff --name-only
done
rm "$HOME/profile" "$HOME/.gitconfig"
git add a; echo 5 >> a; echo n > new; echo m > d/m; mkdir u; echo u > u/f; git add new
for f in "status" "status --porcelain" "status --porcelain=v1 -b" "status -s" "status -sb" "status --short --branch -uno" "status -s -uall" \
  "status --porcelain --no-renames" "diff --name-only" "diff --name-only --cached" "diff --staged --name-only" "diff --name-only HEAD~1" \
  "diff --name-only HEAD~2 HEAD" "diff --name-only HEAD~2..HEAD" "diff --name-only origin/main" "status -z" "status -sz" "status --porcelain -z -b" "-c core.quotepath=false status --porcelain" \
  "config user.name" "config --get --bool core.bare" "config --get no.such" "remote -v" "remote get-url origin" "worktree list" "worktree list --porcelain" "ls-files" "ls-files -z" "ls-files -o --exclude-standard" "ls-files -m" "ls-files -s" "status -su" "status -suno" "for-each-ref --format=%(refname:short) refs/heads" "symbolic-ref --short HEAD"; do
  # shellcheck disable=SC2086
  same bgit git $f
done
rm b; same bgit git status
same bgit git diff --stat
same bgit git diff --name-status
same bgit git diff --name-only HEAD~1...HEAD
same bgit git diff --name-only
for f in "status --ignored" "status --porcelain=v2" "status --renames" "status -- a" "log -n 2" "log --oneline -n 2" "log --format=%H" \
  "log --stat" "log --graph --oneline" "log -p -1" "diff" "diff --cached" "diff --name-only -z" \
  "diff --name-only no-such-rev" "rev-parse HEAD~1..HEAD" "rev-parse --unknown-option" "rev-parse --" "worktree list -v" "stash list" "config demo.written yes" "-c user.name=X config user.name" "remote show" "symbolic-ref demo refs/heads/main" "no-such-command" "--version" "push --help-me"; do
  # shellcheck disable=SC2086
  same git git $f
done
for f in HEAD "--short HEAD" "--short=10 HEAD" "--abbrev-ref HEAD" "--symbolic-full-name HEAD" "--verify --quiet HEAD" \
  --show-toplevel --git-dir --absolute-git-dir --git-common-dir --is-inside-work-tree --is-bare-repository; do
  # shellcheck disable=SC2086
  same bgit git rev-parse $f
done
same bgit git -C d rev-parse --git-dir --show-toplevel HEAD
same bgit git -C "$tmp/up.git" rev-parse --is-bare-repository
export BLOODTOOLS_SHIM_GIT=0; same git git rev-parse HEAD; unset BLOODTOOLS_SHIM_GIT
# A state that bgit describes otherwise belongs to Git.
git rm -q --cached d/c; git mv a moved; same git git status; same git git status --porcelain; same bgit git status --porcelain --no-renames
same git git diff --name-only --cached; same bgit git diff --name-only --cached --no-renames
git reset -q --hard
echo 'sp ace' > 'sp ace'; same git git status; same bgit git status --porcelain; rm 'sp ace'
echo i > ita; git add -N ita; same git git status; same bgit git status --porcelain; git reset -q; rm ita
echo q > main; same git git diff --name-only main; rm main
git config status.short true; same git git status; git config --unset status.short
printf '[include]\n\tpath = x\n' > "$HOME/.gitconfig"; same git git status; rm "$HOME/.gitconfig"
(cd d && same git git status) ; ok
export LC_ALL=sv_SE.UTF-8; same git git status; export LC_ALL=C
export GIT_DIR="$repo/.git"; same git git status; unset GIT_DIR
git checkout -q --detach; same git git status; git checkout -q main
git worktree add -q "$tmp/tree" -b side; cd "$tmp/tree"; echo w >> a; same bgit git status; same bgit git diff --name-only; git commit -qam side; cd "$repo"
same bgit git -C "$tmp/tree" rev-parse --show-toplevel --git-dir --git-common-dir HEAD
echo x >> a; git commit -qam x; git merge -q side > /dev/null 2>&1 || true
same git git status; same git git status --porcelain; same git git diff --name-only; git merge --abort
git init -q nested; (cd nested && git config user.name T && git config user.email t@example.com && git commit -q --allow-empty -m n); git add nested 2> /dev/null
git commit -qm link; (cd nested && git commit -q --allow-empty -m n2); same git git status; rm -rf nested; git reset -q --hard HEAD~1
git reset -q --hard origin/main~0; git update-ref refs/remotes/origin/main side; same git git status
cd "$tmp/home"; same git git status; cd "$repo"
bad=$(printf 'caf\351'); same git git rev-parse "$bad"
echo 'echo hooked >> "$HOME/hooks"' > .git/hooks/pre-commit; chmod +x .git/hooks/pre-commit
echo h >> a; git add a; : > "$log"
PATH="$shims:$plain" git commit -qm hook; [ "$(route)" = git ] && [ -s "$HOME/hooks" ] || die "git commit skipped the hook"; ok
echo h2 >> a; git add a
BLOODTOOLS_SHIM_GIT_COMMIT=1 PATH="$shims:$plain" git commit -m opted > /dev/null 2>&1
[ "$(route)" = bgit ] && [ "$(git log -1 --format=%s)" = opted ] || die "git commit did not reach bgit"; ok
for v in BGIT_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; same git git status; unset "$v"; done
echo x | PATH="$shims:$plain" git hash-object --stdin | grep -q 587be6b4c3f93f93c489c0111bba5596147a26cb; ok
echo "PASS git"

# grep. Test the real platform program, including pipe and file errors.
mkdir -p "$tmp/literal/one"; cd "$tmp/literal"
note grep "$tmp/real" "$grep_bin"
printf 'needle needle\nNeedle\nn.e\nother\n' > one/sample
for flag in -n -in -F -l -H -h -c -Hc -Hn -hn -v -q -o -w -x -m1 -C1 -E; do same "$shim" grep "$flag" needle one/sample; done
# What lies beside the file does not matter.
mkdir one/nested; cp one/sample one/nested/sample
same "$shim" grep needle one/sample
rm one/nested/sample; rmdir one/nested
same "$shim" grep -F n.e one/sample
same "$shim" grep missing one/sample
[ "$b" = 1 ] || die "a search without a match"
same "$shim" grep -c missing one/sample
same "$shim" grep 'n.e' one/sample
same "$shim" grep -e Needle -e other -A 1 -B 1 -n -- one/sample
same "$shim" grep needle one/sample one/sample
ln -s one/sample link
same "$shim" grep needle link
same grep grep needle missing
same grep grep needle one/sample missing
same grep grep -r needle one
same grep grep -b needle one/sample
same grep grep '\(n\)eedl\1' one/sample
export BLOODTOOLS_SHIM_GREP_DIRS=1
same "$shim" grep -rn needle one
same "$shim" grep -Rh needle one
unset BLOODTOOLS_SHIM_GREP_DIRS
printf 'needle\0\n' > binary
same grep grep needle binary
# The fence: this process never reads a file with the name of a secret, or a second name of any file.
ln one/sample hard; echo 'needle=PRIVATE' > server.pem; ln -s server.pem harmless
for f in hard server.pem harmless; do same grep grep needle "$f"; done
rm hard harmless server.pem
for v in BCODE_OFF=1 BLOODTOOLS_SHIM_GREP=0 BLOODTOOLS_SHIMS_OFF=1; do
  export "${v?}"; same grep grep needle one/sample; unset "${v%%=*}"
done
: > "$log"
printf 'needle\n' | PATH="$shims:$plain" grep -n needle > "$tmp/pipe"
[ ! -s "$log" ] && [ "$(cat "$tmp/pipe")" = 1:needle ] || die 'grep pipe'; ok
: > "$log"; code=0
printf 'needle\n' | PATH="$shims:$plain" grep missing > /dev/null || code=$?
[ ! -s "$log" ] && [ "$code" = 1 ] || die 'grep pipe without a match'; ok
# What was read before the surprise reaches the real program too.
printf 'needle one\nneedle \0 two\n' | grep -c needle > "$tmp/a.out"; : > "$log"
printf 'needle one\nneedle \0 two\n' | PATH="$shims:$plain" grep -c needle > "$tmp/b.out"
cmp "$tmp/a.out" "$tmp/b.out" && [ "$(route)" = grep ] || die 'grep pipe with a binary tail'; ok
rm "$tmp/real/grep"
echo "PASS grep"

# rg.
mkdir -p "$tmp/src/sub"; cd "$tmp/src"
printf 'one\nneedle a\nthree\nfour\nNeedle b\nsix\nseven\neight\nnine\nneedle (c)\nå needle\n' > sub/f.txt
printf 'needle g' > sub/g.txt; printf 'needle\r\n' > sub/crlf.txt; printf 'needle \0 x\n' > sub/bin.txt; echo top needle > top.txt
for f in "needle sub/f.txt" "-n needle sub/f.txt" "-in needle ./sub/f.txt" "-i needle sub/f.txt" "-l needle sub/f.txt" "-F (c) sub/f.txt" "-iF (C) sub/f.txt" "-n -C 1 needle sub/f.txt" "-nC2 needle sub/f.txt" \
  "-A 1 -B 0 needle sub/f.txt" "--context=9 --line-number needle sub/f.txt" "needle sub/g.txt" "-inB1 needle sub/f.txt" "needle top.txt" "need.e sub/f.txt" "-F need.e sub/f.txt" "absent sub/f.txt" \
  "-c needle sub/f.txt" "-e needle sub/f.txt" "-v needle sub/f.txt" "-nq needle sub/f.txt" "-w needle sub/f.txt" "needle sub/crlf.txt"; do
  # shellcheck disable=SC2086
  same "$shim" rg $f
done
for f in "needle" "needle ." "needle sub" "-C 1 -A 5 needle sub/f.txt" "-o needle|top sub/f.txt" "needle sub/bin.txt" "needle missing.txt" "-g *.txt needle sub/f.txt" \
  "--type py needle sub/f.txt" "--json needle sub/f.txt" "-P needle sub/f.txt" "--replace x needle sub/f.txt" "needle sub/f.txt sub/g.txt" "--files" "--version"; do
  # rg prints several files in any order.
  # shellcheck disable=SC2086
  case "$f" in needle|"needle ."|"needle sub"|"needle sub/f.txt sub/g.txt"|--files)
    : > "$log"; rg $f < /dev/null | sort > "$tmp/a.out"; : > "$log"
    PATH="$shims:$plain" rg $f < /dev/null | sort > "$tmp/b.out"
    cmp "$tmp/a.out" "$tmp/b.out" && [ "$(route)" = rg ] || die "rg $f"; ok ;;
  --json*) : > "$log"; PATH="$shims:$plain" rg $f | grep -q '"type":"match"' && [ "$(route)" = rg ] || die "rg $f"; ok ;; # holds timings
  *) same rg rg $f ;; esac
done
: > "$log"; [ "$(echo piped needle | PATH="$shims:$plain" rg needle)" = 'piped needle' ] && [ ! -s "$log" ] || die "rg stdin"; ok
rm sub/crlf.txt sub/bin.txt
export BLOODTOOLS_SHIM_RG_DIRS=1
for f in "needle" "-n needle ." "needle sub/" "-l needle sub" "-n -g f*.txt needle" "-in -C1 needle sub"; do
  # shellcheck disable=SC2086
  rg --sort path $f < /dev/null > "$tmp/a.out"; : > "$log"
  # shellcheck disable=SC2086
  PATH="$shims:$plain" rg $f < /dev/null > "$tmp/b.out"
  diff "$tmp/a.out" "$tmp/b.out" >&2 && [ "$(route)" = bcode ] || die "rg $f in a directory"; ok
done
same rg rg absent
[ "$(echo piped needle | PATH="$shims:$plain" rg needle)" = 'piped needle' ] || die "rg stdin with directories on"; ok
unset BLOODTOOLS_SHIM_RG_DIRS
for v in BCODE_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; same rg rg needle sub/f.txt; unset "$v"; done
echo "PASS rg"

# jq. Compare bytes and exit status, including failures after a pipe has been read.
mkdir "$tmp/json"; cd "$tmp/json"
echo '{"z":false,"a":"hello"}' > one.json
printf '{"id":1}\n{"id":2}\n' > many.jsonl
echo '.id' > field.jq
same bjq jq . one.json
same bjq jq -r .a one.json
same bjq jq -c '.id' many.jsonl
same bjq jq -s 'map(.id)' many.jsonl
same bjq jq -n --arg name "-C" --argjson count 3 '{name:$name,count:$count}'
same bjq jq --tab -S . one.json
same bjq jq -e .z one.json
same bjq jq -e empty one.json
same bjq jq -f field.jq many.jsonl
same bjq jq --from-file field.jq many.jsonl
same bjq jq --compact-output --sort-keys . one.json many.jsonl
same bjq jq --raw-output --slurp '.[0].id' many.jsonl
same bjq jq --null-input --exit-status false
for flag in -M -j -R -a --raw-output0; do same bjq jq "$flag" . one.json; done
for width in 1 2 3 4 5 6 7; do same bjq jq --indent "$width" . one.json; done
same bjq jq --rawfile data one.json -n '$data'
same bjq jq --slurpfile rows many.jsonl -n '$rows'
same bjq jq -n --args '$ARGS.positional' hello world
same bjq jq -n --jsonargs '$ARGS.positional' 1 true
same bjq jq -n -- '[1,2]'
same bjq jq -r '"value=\(.a | @json)" # comment' one.json
same bjq jq -n '"a\nb" | test("a.b";"m"), match("a|a."; "l")'
same bjq jq -n '[range(4)] | reduce .[] as $x (0; .+$x)'
same bjq jq -n '"hello" | sub("e";"E"), gsub("l";"L")'
same bjq jq -n '[1,2,3] | del(.[0]) | [limit(1;.[])]'
same bjq jq -n '[try ("x" | fromjson) catch "bad", (1 | tojson | fromjson)]'
# jq has trim since 1.7.1.
if jq -n '"" | trim' > /dev/null 2>&1; then same bjq jq -n '"  abc " | trim | ltrimstr("a") | rtrimstr("c")'; fi
same bjq jq -n '0 | in([1,2])'
same bjq jq -n 'INDEX([{"a":"x"}][]; .a)'
same bjq jq -n '[-1.2 | floor,ceil,round,abs]'
same bjq jq -n '0 | todate | fromdate'
same bjq jq -n '[[],{},"a",1] | map(arrays, objects, strings, numbers)'
same bjq jq -ne '"bye" | halt_error(7)'
same bjq jq -ne '"bye" | halt_error(2)'
same jq jq -n --raw-output0 '"a\u0000b"'
[ "$b" = 5 ] && [ "$(head -1 "$log")" = bjq ] || die "raw-output0 NUL"
for flag in -C --color-output --stream --seq --unbuffered; do same jq jq "$flag" . one.json; done
same jq jq -L . . one.json
same jq jq -n builtins
same jq jq -n 'include "missing"; .'
same jq jq -n 'import "missing" as mod; .'
same jq jq schema one.json
same jq jq --stream-errors . one.json
same jq jq -i . one.json
same jq jq --in-place . one.json
cp one.json input.yml; same jq jq . input.yml
for v in BJQ_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; same jq jq . one.json; unset "$v"; done
export BLOODTOOLS_SHIM_JQ=0
same jq jq . one.json
"$hub" shims status --dir "$shims" --json | jq -e '.shims[3] | .installed and .switched_off and .blood_tool=="bjq"' > /dev/null; ok
unset BLOODTOOLS_SHIM_JQ
piped() {
  want=$1; shift
  a=0; cat many.jsonl | jq "$@" > "$tmp/a.out" 2> "$tmp/a.err" || a=$?
  : > "$log"
  b=0; cat many.jsonl | PATH="$shims:$plain" jq "$@" > "$tmp/b.out" 2> "$tmp/b.err" || b=$?
  [ "$(route)" = "$want" ] && [ "$a" = "$b" ] && cmp "$tmp/a.out" "$tmp/b.out" && cmp "$tmp/a.err" "$tmp/b.err" || die "jq pipe $* via $(route), exit $b vs $a"
  ok
}
piped bjq -rc .id
piped jq --indent 0 .
piped jq -c --indent 0 .
piped bjq -R .
piped bjq -n '[inputs]'
piped bjq -n 'input'
piped bjq -c . one.json - many.jsonl -
piped jq 'not_a_function'
piped jq '.['
# A real terminal makes jq add colors automatically.
: > "$log"
case $(uname -s) in
  Darwin) PATH="$shims:$plain" script -q /dev/null jq -n true < /dev/null > /dev/null ;;
  Linux) PATH="$shims:$plain" script -qec 'jq -n true' /dev/null < /dev/null > /dev/null ;;
esac
[ "$(route)" = jq ] || die "terminal used bjq"; ok
mv "$tmp/bin/bjq" "$tmp/bjq.kept"
piped jq .
printf '#!/bin/sh\necho bjq >> "%s"\ncat\necho rejected >&2\nexit 78\n' "$log" > "$tmp/bin/bjq"; chmod +x "$tmp/bin/bjq"
piped jq -c .
piped jq -n '[inputs]'
echo 'input' > read.jq
piped jq -n -f read.jq
[ "$(head -1 "$log")" = bjq ] || die "missing bjq retry"; ok
mv "$tmp/bjq.kept" "$tmp/bin/bjq"
echo "PASS jq"

# pytest.
mkdir "$tmp/py"; cd "$tmp/py"
printf 'def test_ok():\n    assert 1 + 1 == 2\n' > test_ok.py; printf 'def test_no():\n    assert 1 == 2\n' > test_no.py
py() { want=$1; code=$2; shift 2; : > "$log"; got=0; PATH="$shims:$plain" pytest "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || got=$?
  [ "$(route)" = "$want" ] && [ "$got" = "$code" ] || { cat "$tmp/b.err" >&2; die "pytest $*: $(route) exit $got"; }; ok; }
py btest 0 test_ok.py
py btest 0 -q test_ok.py::test_ok
py btest 1 test_no.py --compact
printf 'def test_login(): assert True\ndef test_login_slow(): assert False\ndef test_other(): assert False\n' > test_select.py
py btest 0 -k "login and not slow" test_select.py
py btest 5 -k absent test_select.py
for flag in -x --exitfirst; do
  py btest 1 test_select.py "$flag"
  grep -Fq 'test_login_slow' "$tmp/b.err" && ! grep -Fq 'test_other' "$tmp/b.err" || die "$flag did not stop"; ok
done
for cfg in pytest.ini setup.cfg pyproject.toml; do
  case $cfg in
    pytest.ini) echo '[pytest]' ;;
    setup.cfg) echo '[tool:pytest]' ;;
    pyproject.toml) echo '[tool.pytest.ini_options]' ;;
  esac > "$cfg"
  echo 'addopts = "-m smoke"' >> "$cfg"
  same pytest pytest -k login -x test_select.py; rm "$cfg"
done
py pytest 0 -x --tb=short; py pytest 0 'test_ok.py::test_ok[1]'; py pytest 5 --boom
for v in BTEST_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; py pytest 0 test_ok.py; unset "$v"; done
same pytest pytest --term
# btest would run the tests that these settings leave out.
printf '[pytest]\naddopts = -m "not slow"\n' > pytest.ini; py pytest 0 test_ok.py
mkdir sub; cp test_ok.py sub/; (cd sub && py pytest 0 test_ok.py); mv pytest.ini sub/; py pytest 0 sub/test_ok.py; py btest 0 test_ok.py; rm -r sub
export PYTEST_ADDOPTS=-x; py pytest 0 test_ok.py; unset PYTEST_ADDOPTS
mv "$tmp/bin/btest" "$tmp/btest.kept"
py pytest 0 test_ok.py
printf '#!/bin/sh\necho btest >> "%s"\nexit 78\n' "$log" > "$tmp/bin/btest"; chmod +x "$tmp/bin/btest"
py btest 78 test_ok.py
[ "$(cat "$log")" = btest ] || die "exit 78 replayed a test"; ok
printf '#!/bin/sh\necho btest >> "%s"\necho rejected >&2\necho junk\nexit 2\n' "$log" > "$tmp/bin/btest"
for flag in -k -x --exitfirst; do
  py btest 2 "$flag" login
  [ "$(cat "$log")" = btest ] || die "exit 2 replayed a test"; ok
done
# The child of the shim sees no shims.
printf '#!/bin/sh\necho btest >> "%s"\ncommand -v git\n' "$log" > "$tmp/bin/btest"
py btest 0 test_ok.py; grep -Fqx "$tmp/real/git" "$tmp/b.out"; ok
mv "$tmp/btest.kept" "$tmp/bin/btest"
echo "PASS pytest"

# Test-runner shims use btest's reporter. Compare stock verdicts and assert the route.
note python3 "$tmp/real" "$python_bin"
mkdir tests; : > tests/__init__.py
printf 'import unittest\nclass TestCase(unittest.TestCase):\n    def test_42(self): self.assertTrue(True)\n' > tests/test_good.py
printf 'import unittest\nclass TestCase(unittest.TestCase):\n    def test_bad(self): self.fail("expected")\n' > test_bad.py
runner() {
  want=$1; shift
  real=0; "$python_bin" "$@" > "$tmp/a.out" 2> "$tmp/a.err" < /dev/null || real=$?
  : > "$log"
  got=0; PATH="$shims:$plain" python3 "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || got=$?
  [ "$(head -1 "$log")" = "$want" ] && [ "$got" = "$real" ] || {
    cat "$tmp/b.err" >&2; die "$*: $(cat "$log") exit $got, expected $want $real"
  }
  ok
}
runner btest -u -B -m pytest -q test_ok.py
runner btest -B -m unittest tests/test_good.py
runner btest -m pytest -q test_ok.py
runner btest -m pytest -x test_no.py
runner btest -m unittest -v tests/test_good.py
runner btest -m unittest --failfast test_bad
runner btest -m unittest -k 42 tests/test_good.py
runner python3 -m unittest discover -s tests
runner python3 -m unittest -b test_bad
runner python3 -m pytest --tb=short test_ok.py
runner python3 -m pytest --compact test_ok.py
touch conftest.py; runner python3 -m pytest test_ok.py; rm conftest.py
PYTEST_ADDOPTS=-x; export PYTEST_ADDOPTS; runner python3 -m pytest test_ok.py; unset PYTEST_ADDOPTS
export PYTHONPATH="$tmp"; runner python3 -m unittest test_bad; unset PYTHONPATH
for v in BTEST_OFF=1 BLOODTOOLS_SHIM_PYTHON=0 BLOODTOOLS_SHIMS_OFF=1; do
  export "${v?}"; runner python3 -m unittest tests/test_good.py; unset "${v%%=*}"
done
same python3 python3 -c 'import sys; print(sys.executable); sys.exit(3)'
echo 'print("script")' > example.py
same python3 python3 example.py
"$python_bin" -m venv --without-pip .venv
export VIRTUAL_ENV="$PWD/.venv"
for depth in 0 2 3; do
  exe=$(BLOODTOOLS_SHIM_DEPTH="$depth" PATH="$shims:$VIRTUAL_ENV/bin:$plain" python3 -c 'import sys; print(sys.executable)')
  [ "$exe" = "$VIRTUAL_ENV/bin/python3" ] || die "venv depth $depth: $exe"; ok
done
# No program should run during explanation. Test both entry points without
# following the interpreter symlink or running an imported module twice.
ln -s "$tmp/real/pytest" "$VIRTUAL_ENV/bin/pytest"
for tool in pytest python3; do
  if [ "$tool" = pytest ]; then set -- pytest -q test_ok.py; else set -- python3 -m unittest tests/test_good.py; fi
  PATH="$shims:$VIRTUAL_ENV/bin:$plain" "$hub" shim explain --json -- "$@" |
    jq -e --arg v "$VIRTUAL_ENV/bin/" '(.logged|endswith("-venv")) and (.argv[-1]|startswith($v)) and (.may_retry==false)' >/dev/null || die "venv route $tool"
  ok
done
rm -r .venv
unset VIRTUAL_ENV
# bpython takes the place of a missing interpreter. Next to one it runs on request, for plain programs.
export BLOODTOOLS_SHIM_BPYTHON=1
same bpython python3 -c 'import json, sys; print(json.dumps({"a": [1, 2.5]})); sys.exit(3)'
[ "$b" = 3 ] || die "bpython lost the exit status"
printf 'import re, sys\nfrom collections import Counter\nprint(sorted(Counter(re.findall("[a-z]", sys.argv[1])).items()))\n' > count.py
same bpython python3 count.py banana
same bpython python3 -B -u count.py banana
same python3 python3 -c 'import sys; print(sys.version)'
same python3 python3 -c 'import ctypes; print(ctypes.sizeof(ctypes.c_int))'
same python3 python3 -X utf8 count.py banana
echo 'import helper' > uses.py; echo 'print("beside")' > helper.py
same python3 python3 uses.py
export VIRTUAL_ENV="$PWD/env"; same python3 python3 count.py banana; unset VIRTUAL_ENV
mkdir .venv; same python3 python3 count.py banana; rmdir .venv
unset BLOODTOOLS_SHIM_BPYTHON
same python3 python3 count.py banana
if [ ! -x /usr/bin/python3 ]; then
  : > "$log"; [ "$(PATH="$shims" python3 -c 'import ssl, sqlite3; print("alone")')" = alone ] && [ "$(route)" = bpython ] || die "no bpython without a real python3"; ok
fi
echo "PASS Python test runners, bpython, passthrough and nested virtualenv"

# shim explain takes the same decision and runs nothing.
cd "$repo"; : > "$log"
explain() { PATH="$shims:$plain" "$hub" shim explain --json -- "$@"; }
explain git -c core.quotepath=false status --porcelain | jq -e --arg bgit "$tmp/bin/bgit" '.route=="blood" and .tool=="bgit" and .path==$bgit and .argv==["status","--porcelain"] and .logged=="bgit/git-status"' > /dev/null || die "explain git status"; ok
explain grep -n a a | jq -e '.route=="blood" and .in_process and .reason=="exact"' > /dev/null || die "explain grep"; ok
explain git log -1 | jq -e --arg git "$tmp/real/git" '.route=="stock" and .path==$git and .reason=="flags" and .logged=="bshim/git-fallback:log"' > /dev/null || die "explain git log"; ok
explain python3 count.py | jq -e '.route=="stock" and .reason=="stock"' > /dev/null || die "explain python3"; ok
BGIT_OFF=1 explain git status | jq -e '.reason=="off" and (.detail|contains("BGIT_OFF"))' > /dev/null || die "explain a switch"; ok
"$hub" shim explain -- git log -1 | grep -q 'goes to  the real git'; ok
! grep -q -v jq "$log" || die "shim explain ran a tool: $(cat "$log")"; ok
echo "PASS shim explain"

# Loops.
cd "$repo"
none() { code=0; "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || code=$?; }
none env PATH="$shims" "$shims/pytest" --tb=short
if [ -x /usr/bin/pytest ]; then ok; else [ "$code" = 2 ] || die "only shims on PATH: exit $code"; ok; fi
ln -s "$shims" "$tmp/alias"; mkdir "$tmp/other"; ln -s "$hub" "$tmp/other/git"
: > "$log"; PATH="$shims:$tmp/alias:$tmp/other:$plain" git log -1 > /dev/null; [ "$(cat "$log")" = git ] || die "a second shim directory was used"; ok
for d in one two; do mkdir "$tmp/$d"; cp "$hub" "$tmp/$d/git"; cp "$hub" "$tmp/$d/rg"; done
none env PATH="$tmp/one:$tmp/two" git rev-parse HEAD; [ "$code" = 0 ] && [ "$(cat "$tmp/b.out")" = "$(git rev-parse HEAD)" ] || die "copies of the hub: exit $code"; ok
mkdir "$tmp/wrap"; printf '#!/bin/sh\necho again >> "%s"\nexec pytest "$@"\n' "$log" > "$tmp/wrap/pytest"; chmod +x "$tmp/wrap/pytest"
if [ ! -x /usr/bin/pytest ]; then
  : > "$log"; none env PATH="$shims:$tmp/wrap:/usr/bin:/bin" pytest --tb=short
  [ "$code" = 126 ] && [ "$(wc -l < "$log" | tr -d ' ')" -le 8 ] && grep -q 'keeps calling itself' "$tmp/b.err" || die "wrapper loop: exit $code"; ok
fi
: > "$log"; none env BLOODTOOLS_SHIM_DEPTH=2 PATH="$shims:$plain" git status; [ "$code" = 0 ] && [ ! -s "$log" ] || die "depth 2 did not use /usr/bin/git"; ok
none env BLOODTOOLS_SHIM_DEPTH=8 PATH="$shims:$plain" git status; [ "$code" = 126 ] || die "depth 8 ran"; ok
printf '#!/bin/sh\nyes | head -1\n(yes; echo "yes $?" >&2) | head -1\n' > "$tmp/real/pytest"; same '' pytest --tb=short pipe
none env BLOODTOOLS_SHIM_DEPTH=8 PATH="$shims:$plain" jq -n true; [ "$code" = 126 ] || die "jq depth 8"; ok
: > "$log"; none env BLOODTOOLS_SHIM_DEPTH=2 PATH="$shims:$plain" jq -n true
[ "$code" = 0 ] && [ "$(route)" != bjq ] || die "nested jq used bjq"; ok
: > "$log"; PATH="$shims:$tmp/alias:$plain" jq -nC true > /dev/null
[ "$(cat "$log")" = jq ] || die "a second jq shim was used"; ok
echo "PASS loop guard, nested calls and signals"

# Telemetry: one row for each call that a shim passes on, with constant labels only.
events="$tmp/events"
export BLOODTOOLS_TELEMETRY=1 BLOODTOOLS_TELEMETRY_FILE="$events"
row='^{"ts":[0-9]*,"tool":"bshim","cmd":"%s-fallback:[a-z0-9-]*","project":"%s","us":[0-9]*,"rss_kb":[1-9][0-9]*,"out_bytes":0,"est_tokens":0,"exit":%s}$'
# falls TOOL PROJECT EXIT ARGS...: the real tool answers, and exactly one row says so.
falls() {
  t=$1; p=$2; e=$3; shift 3
  same "$t" "$t" "$@"
  # shellcheck disable=SC2059
  [ "$(grep -c '"tool":"bshim"' "$events")" = 1 ] && grep -q "$(printf "$row" "$t" "$p" "$e")" "$events" || die "$t $*: $(cat "$events")"
  ! grep -q -e PRIVATE -e / "$events" || die "$t $*: the log holds an argument or a path"
  rm "$events"; ok
}
cat > "$tmp/real/pytest" <<END
#!/bin/sh
echo pytest >> "$log"
echo "got \$*"
exit 5
END
cd "$repo"
note grep "$tmp/real" "$grep_bin"
# The assertion helpers also call grep, so remove the wrapper before later route checks.
falls grep repo 0 -b 'a.*PRIVATE' a
rm "$tmp/real/grep"
falls python3 repo 0 -c 'print("PRIVATE")'
falls git repo 0 log --grep=PRIVATE; falls git repo 0 rev-parse HEAD..no-such-PRIVATE; (cd d && falls git repo 0 status)
falls git repo 0 rev-parse --unknown-PRIVATE
falls git repo 0 init --template="$tmp/templates" -q "$tmp/templated"
falls git repo 0 add -p
same bgit git -C "$tmp/stage" init -q
same bgit git add a
same bgit git rev-parse --short HEAD
same bgit git rev-parse --verify -q missing
same bgit git rev-parse missing
same git git rev-parse HEAD~1..HEAD
BLOODTOOLS_TELEMETRY=0 "$hub" stats --file "$events" --json | jq -e '.shims[] | select(.name=="git" and .blood_calls==5 and .fallback_calls==1)' || die "git probe counted twice"
rm "$events"; ok
# The shim waits for a call with bytes that are not UTF-8, so the row holds the real exit status.
falls git repo 128 rev-parse "$bad"
for v in BGIT_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; falls git repo 0 status; unset "$v"; done
cd "$tmp/src"
falls rg src 0 -o 'needle|PRIVATE' sub/f.txt; falls rg src 0 --stats-PRIVATE needle sub/f.txt; falls rg src 0 'top needle' .
export BCODE_OFF=1; falls rg src 0 needle sub/f.txt; unset BCODE_OFF
cd "$tmp/py"
falls pytest py 0 --tb=short -k PRIVATE; export BTEST_OFF=1; falls pytest py 0 test_ok.py; unset BTEST_OFF
printf '[pytest]\naddopts = -q\n' > pytest.ini; falls pytest py 0 test_ok.py; rm pytest.ini
falls python3 py 0 -m pytest --version
falls python3 py 0 -m unittest --help
cd "$tmp/json"
falls jq json 0 -C --arg x PRIVATE . one.json
falls jq json 0 --stream . one.json
falls jq json 0 -L . . one.json
falls jq json 0 '.[' one.json
# A successful query and a rejected probe in the same project and second.
PATH="$shims:$plain" jq -r .a one.json > /dev/null
PATH="$shims:$plain" jq '.[' one.json > /dev/null 2>&1 || [ "$?" = 3 ]
BLOODTOOLS_TELEMETRY=0 "$hub" stats --file "$events" --json | jq -e '.shims[] | select(.name=="jq" and .blood_calls==1 and .fallback_calls==1)' > /dev/null || die "jq probe counted twice"; ok
rm "$events"
export BLOODTOOLS_SHIM_JQ=0; falls jq json 0 . one.json; unset BLOODTOOLS_SHIM_JQ
same bjq jq -r .a one.json
# Blood logs its own hits.
cd "$repo"; same bgit git status --porcelain; cd "$tmp/src"; same "$shim" rg needle sub/f.txt; same "$shim" grep PRIVATE sub/f.txt; cd "$tmp/py"; py btest 0 test_ok.py
[ ! -e "$events" ] || ! grep -q bshim "$events" || die "a hit wrote a bshim row"; ok
# The shim answers grep itself and still logs the call: once, with the exit status and without its words.
[ "$(grep -c '"tool":"bcode","cmd":"grep",.*"exit":1}$' "$events")" = 1 ] && [ "$(grep -c '"tool":"bcode"' "$events")" = 2 ] && ! grep -q PRIVATE "$events" || die "the rows of grep and rg: $(cat "$events")"; ok
rm -f "$events"
# Who ran the call, when the caller says so in the environment.
export BLOODTOOLS_TELEMETRY_MODEL=demo-1 BLOODTOOLS_TELEMETRY_ACCOUNT=work BLOODTOOLS_TELEMETRY_PROVIDER=example BLOODTOOLS_TELEMETRY_SESSION=example-1 BLOODTOOLS_TELEMETRY_WORKTREE=topic
cd "$repo"; same git git log -n 1; same bgit git rev-parse HEAD; cd "$tmp/src"; same "$shim" grep needle sub/f.txt
[ "$(grep -c '"exit":0,"model":"demo-1","account":"work","provider":"example","session":"example-1","worktree":"topic"}$' "$events")" = 3 ] || die "attribution: $(cat "$events")"; ok
BLOODTOOLS_TELEMETRY=0 "$hub" stats --file "$events" --days 0 --session example-1 --worktree topic --kind fallback --outcome fallback --by-provider --by-day --by-outcome --json |
  jq -e '.total_calls==1 and .by_provider[0].name=="example" and .by_day[0].calls==1 and .by_outcome[0].outcome=="fallback"' >/dev/null || die "fallback cohort"
ok
unset BLOODTOOLS_TELEMETRY_MODEL BLOODTOOLS_TELEMETRY_ACCOUNT BLOODTOOLS_TELEMETRY_PROVIDER BLOODTOOLS_TELEMETRY_SESSION BLOODTOOLS_TELEMETRY_WORKTREE
rm -f "$events"
cd "$repo"
for v in BLOODTOOLS_TELEMETRY=0 BLOODTOOLS_NO_TELEMETRY=1; do
  export "${v?}"; same git git log -n 1; same pytest pytest --tb=short; same rg rg -o 'needle|top' "$tmp/src/sub/f.txt"; same "$shim" rg needle "$tmp/src/sub/f.txt"
  same jq jq -nC true
  [ ! -e "$events" ] || die "$v wrote a row"; ok
  unset "${v%%=*}"
done
# A log that cannot be written changes nothing.
export BLOODTOOLS_TELEMETRY_FILE="$tmp"; same git git log -n 1; export BLOODTOOLS_TELEMETRY_FILE="$events"
echo "PASS telemetry"

now=$(date +%s)
blood_row() { printf '{"ts":%s,"tool":"%s","cmd":"%s","project":"repo","us":9000,"rss_kb":2048,"out_bytes":4,"est_tokens":1,"exit":0}\n' "$now" "$1" "$2" >> "$events"; }
blood_row bgit log; blood_row bgit log; blood_row bgit log; blood_row btest pytest; blood_row bcode read; blood_row bjq query
stats() { BLOODTOOLS_TELEMETRY=0 "$hub" stats --file "$events" "$@"; }
stats > "$tmp/before"; ! grep -q Shims "$tmp/before" || die "stats shows shims without fallbacks"; ok
! stats --json | grep -q shims || die "stats --json shows shims without fallbacks"; ok
PATH="$shims:$plain" git log -n 1 > /dev/null
for _ in 1 2 3; do PATH="$shims:$plain" rg -o 'needle|top' "$tmp/src/sub/f.txt" > /dev/null; done
PATH="$shims:$plain" jq -nC true > /dev/null
stats | grep -Fqx 'Shims: git 3 Blood / 1 fallback (75%) · pytest 1 Blood / 0 fallback (100%) · rg 1 Blood / 3 fallback (25%) · jq 1 Blood / 1 fallback (50%)' || die "stats: $(stats)"; ok
stats --json | grep -Fq '"shims":[{"name":"git","blood_tool":"bgit","blood_calls":3,"fallback_calls":1,"hit_rate_pct":75' || die "stats --json: $(stats --json)"; ok
stats --json | grep -Fq '{"name":"rg","blood_tool":"bcode","blood_calls":1,"fallback_calls":3,"hit_rate_pct":25' || die "stats --json: $(stats --json)"; ok
unset BLOODTOOLS_TELEMETRY_FILE; export BLOODTOOLS_TELEMETRY=0
stats --json | jq -e '[.shims[].name] == ["git","pytest","rg","jq"] and (.shims[3].top_fallbacks == [{reason:"flags",calls:1}]) and .shims[0].top_fallbacks[0].reason=="log"' > /dev/null || die "stats --json"; ok
stats | grep -Fq 'rg fallbacks: regex 3' || die 'top fallback reasons'; ok
echo "PASS stats"

rm "$shims/git"; ln -s /usr/bin/env "$shims/git"; echo keep > "$shims/keep"
"$hub" shims disable --dir "$shims" --json > "$tmp/state"
grep -q '"removed":\["pytest","rg","jq","grep","python3"\],"left":\["git"\]' "$tmp/state" && [ -L "$shims/git" ] && [ -f "$shims/keep" ] && [ ! -e "$shims/rg" ] || die "disable: $(cat "$tmp/state")"; ok
"$hub" shims disable --dir "$tmp/none" | grep -q 'No shims'; ok
[ ! -e "$HOME/.local" ] || die "the default directory was touched"; ok
echo "PASS disable. $checks checks"

code=0; wait "$parity" || code=$?
parity=
cat "$tmp/parity"
[ "$code" = 0 ] || die "the matrix of shims_parity.sh"
echo "PASS every check of shims_e2e.sh"
