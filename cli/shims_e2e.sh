#!/bin/sh
# Run after building ./bloodtools in cli/. Needs git, rg, bgit, bcode and btest on PATH.
# Compares every shim call with the real tool, in a temporary directory. Nothing outside it changes.
set -eu
cd "$(dirname "$0")"
tmp=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/bin" "$tmp/real" "$tmp/home"
cp ./bloodtools "$tmp/bin/bloodtools"
log="$tmp/log"
# Each tool runs behind a script that notes its name, so the log shows the route.
note() { printf '#!/bin/sh\necho %s >> "%s"\nexec "%s" "$@"\n' "$1" "$log" "$3" > "$2/$1"; chmod +x "$2/$1"; }
for t in bgit bcode btest; do note "$t" "$tmp/bin" "$(command -v "$t")"; done
for t in git rg; do note "$t" "$tmp/real" "$(command -v "$t")"; done
printf '#!/bin/sh\necho pytest >> "%s"\necho "pytest got $*"\ncase "$*" in *boom*) exit 5 ;; *term*) kill -TERM $$ ;; esac\n' "$log" > "$tmp/real/pytest"
chmod +x "$tmp/real/pytest"
hub="$tmp/bin/bloodtools"
shims="$tmp/shims"
unset BLOODTOOLS_SHIMS_OFF BGIT_OFF BTEST_OFF BCODE_OFF BLOODTOOLS_SHIM_DEPTH BLOODTOOLS_SHIM_GIT_COMMIT BLOODTOOLS_SHIM_RG_DIRS RIPGREP_CONFIG_PATH || true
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
"$hub" shims enable --dir "$shims" --json | grep -q '"kept":\["git","pytest","rg"\]'; ok
PATH="$shims:$plain" "$hub" shims status --dir "$shims" --json > "$tmp/state"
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

# git.
repo="$tmp/repo"
git init -q --bare "$tmp/up.git"
git init -q "$repo"; cd "$repo"
git symbolic-ref HEAD refs/heads/main
git config user.name T; git config user.email t@example.com
same git git status
same bgit git status --porcelain
echo a > a; echo b > b; mkdir d; echo c > d/c; git add .; git commit -qm one
same bgit git status
git remote add origin "$tmp/up.git"; git push -q -u origin main
same bgit git status
echo 2 >> a; git add a; git commit -qm two
same bgit git status
echo 3 >> a; git add a; git commit -qm three
same bgit git status
echo 4 >> a; same bgit git status
git add a; echo 5 >> a; echo n > new; echo m > d/m; mkdir u; echo u > u/f; git add new
for f in "status" "status --porcelain" "status --porcelain=v1 -b" "status -s" "status -sb" "status --short --branch -uno" "status -s -uall" \
  "status --porcelain --no-renames" "diff --name-only" "diff --name-only --cached" "diff --staged --name-only" "diff --name-only HEAD~1" \
  "diff --name-only HEAD~2 HEAD" "diff --name-only HEAD~2..HEAD" "diff --name-only origin/main"; do
  # shellcheck disable=SC2086
  same bgit git $f
done
rm b; same bgit git status
same bgit git diff --name-only
for f in "status --ignored" "status --porcelain=v2" "status -z" "status -sz" "status --renames" "status -- a" "log -n 2" "log --oneline -n 2" "log --format=%H" \
  "log --stat" "log --graph --oneline" "log -p -1" "diff" "diff --cached" "diff --stat" "diff --name-status" "diff --name-only -z" "diff --name-only HEAD~1...HEAD" \
  "diff --name-only no-such-rev" "rev-parse HEAD" "rev-parse --show-toplevel" "rev-parse --abbrev-ref HEAD" "worktree list" "stash list" "config user.name" "no-such-command" "--version" "push --help-me"; do
  # shellcheck disable=SC2086
  same git git $f
done
# A state that bgit describes otherwise belongs to Git.
git rm -q --cached d/c; git mv a moved; same git git status; same git git status --porcelain; same bgit git status --porcelain --no-renames
same git git diff --name-only --cached; same bgit git diff --name-only --cached --no-renames
git reset -q --hard
echo 'sp ace' > 'sp ace'; same git git status; same bgit git status --porcelain; rm 'sp ace'
echo i > ita; git add -N ita; same git git status --porcelain; git reset -q; rm ita
echo q > main; same git git diff --name-only main; rm main
git config status.short true; same git git status; git config --unset status.short
printf '[include]\n\tpath = x\n' > "$HOME/.gitconfig"; same git git status; rm "$HOME/.gitconfig"
(cd d && same git git status) ; ok
export LC_ALL=sv_SE.UTF-8; same git git status; export LC_ALL=C
export GIT_DIR="$repo/.git"; same git git status; unset GIT_DIR
git checkout -q --detach; same git git status; git checkout -q main
git worktree add -q "$tmp/tree" -b side; cd "$tmp/tree"; echo w >> a; same bgit git status; same bgit git diff --name-only; git commit -qam side; cd "$repo"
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

# rg.
mkdir -p "$tmp/src/sub"; cd "$tmp/src"
printf 'one\nneedle a\nthree\nfour\nNeedle b\nsix\nseven\neight\nnine\nneedle (c)\nå needle\n' > sub/f.txt
printf 'needle g' > sub/g.txt; printf 'needle\r\n' > sub/crlf.txt; printf 'needle \0 x\n' > sub/bin.txt; echo top needle > top.txt
for f in "needle sub/f.txt" "-n needle sub/f.txt" "-in needle ./sub/f.txt" "-i needle sub/f.txt" "-l needle sub/f.txt" "-F (c) sub/f.txt" "-iF (C) sub/f.txt" "-n -C 1 needle sub/f.txt" "-nC2 needle sub/f.txt" \
  "-A 1 -B 0 needle sub/f.txt" "-C 1 -A 5 needle sub/f.txt" "--context=9 --line-number needle sub/f.txt" "needle sub/g.txt" "-inB1 needle sub/f.txt"; do
  # shellcheck disable=SC2086
  same bcode rg $f
done
for f in "needle" "needle ." "needle sub" "absent sub/f.txt" "needle sub/crlf.txt" "needle sub/bin.txt" "needle top.txt" "needle missing.txt" "need.e sub/f.txt" "-F need.e sub/f.txt" "-g *.txt needle sub/f.txt" \
  "--type py needle sub/f.txt" "--json needle sub/f.txt" "-P needle sub/f.txt" "--replace x needle sub/f.txt" "-c needle sub/f.txt" "-e needle sub/f.txt" "-v needle sub/f.txt" "needle sub/f.txt sub/g.txt" "--files" "--version" "-nq needle sub/f.txt"; do
  # rg prints several files in any order.
  # shellcheck disable=SC2086
  case "$f" in needle|"needle ."|"needle sub"|"needle sub/f.txt sub/g.txt"|--files)
    : > "$log"; rg $f < /dev/null | sort > "$tmp/a.out"; : > "$log"
    PATH="$shims:$plain" rg $f < /dev/null | sort > "$tmp/b.out"
    cmp "$tmp/a.out" "$tmp/b.out" && [ "$(route)" = rg ] || die "rg $f"; ok ;;
  --json*) : > "$log"; PATH="$shims:$plain" rg $f | grep -q '"type":"match"' && [ "$(route)" = rg ] || die "rg $f"; ok ;; # holds timings
  *) same rg rg $f ;; esac
done
[ "$(echo piped needle | PATH="$shims:$plain" rg needle)" = 'piped needle' ] || die "rg stdin"; ok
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

# pytest.
mkdir "$tmp/py"; cd "$tmp/py"
printf 'def test_ok():\n    assert 1 + 1 == 2\n' > test_ok.py; printf 'def test_no():\n    assert 1 == 2\n' > test_no.py
py() { want=$1; code=$2; shift 2; : > "$log"; got=0; PATH="$shims:$plain" pytest "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || got=$?
  [ "$(route)" = "$want" ] && [ "$got" = "$code" ] || { cat "$tmp/b.err" >&2; die "pytest $*: $(route) exit $got"; }; ok; }
py btest 0 test_ok.py
py btest 0 -q test_ok.py::test_ok
py btest 1 test_no.py --compact
py pytest 0 -k ok test_ok.py; grep -Fqx 'pytest got -k ok test_ok.py' "$tmp/b.out"; ok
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
py pytest 0 test_ok.py
[ "$(head -1 "$log")" = btest ] || die "78 did not come from btest"; ok
# The child of the shim sees no shims.
printf '#!/bin/sh\necho btest >> "%s"\ncommand -v git\n' "$log" > "$tmp/bin/btest"
py btest 0 test_ok.py; grep -Fqx "$tmp/real/git" "$tmp/b.out"; ok
mv "$tmp/btest.kept" "$tmp/bin/btest"
echo "PASS pytest"

# Loops.
cd "$repo"
none() { code=0; "$@" > "$tmp/b.out" 2> "$tmp/b.err" < /dev/null || code=$?; }
none env PATH="$shims" "$shims/pytest" -k x
if [ -x /usr/bin/pytest ]; then ok; else [ "$code" = 2 ] || die "only shims on PATH: exit $code"; ok; fi
ln -s "$shims" "$tmp/alias"; mkdir "$tmp/other"; ln -s "$hub" "$tmp/other/git"
: > "$log"; PATH="$shims:$tmp/alias:$tmp/other:$plain" git rev-parse HEAD > /dev/null; [ "$(cat "$log")" = git ] || die "a second shim directory was used"; ok
for d in one two; do mkdir "$tmp/$d"; cp "$hub" "$tmp/$d/git"; cp "$hub" "$tmp/$d/rg"; done
none env PATH="$tmp/one:$tmp/two" git rev-parse HEAD; [ "$code" = 0 ] && [ "$(cat "$tmp/b.out")" = "$(git rev-parse HEAD)" ] || die "copies of the hub: exit $code"; ok
mkdir "$tmp/wrap"; printf '#!/bin/sh\necho again >> "%s"\nexec pytest "$@"\n' "$log" > "$tmp/wrap/pytest"; chmod +x "$tmp/wrap/pytest"
if [ ! -x /usr/bin/pytest ]; then
  : > "$log"; none env PATH="$shims:$tmp/wrap:/usr/bin:/bin" pytest -k x
  [ "$code" = 126 ] && [ "$(wc -l < "$log" | tr -d ' ')" -le 8 ] && grep -q 'keeps calling itself' "$tmp/b.err" || die "wrapper loop: exit $code"; ok
fi
: > "$log"; none env BLOODTOOLS_SHIM_DEPTH=2 PATH="$shims:$plain" git status; [ "$code" = 0 ] && [ ! -s "$log" ] || die "depth 2 did not use /usr/bin/git"; ok
none env BLOODTOOLS_SHIM_DEPTH=8 PATH="$shims:$plain" git status; [ "$code" = 126 ] || die "depth 8 ran"; ok
printf '#!/bin/sh\nyes | head -1\n(yes; echo "yes $?" >&2) | head -1\n' > "$tmp/real/pytest"; same '' pytest -k pipe
echo "PASS loop guard, nested calls and signals"

# Telemetry: one row for each call that a shim passes on, with constant labels only.
events="$tmp/events"
export BLOODTOOLS_TELEMETRY=1 BLOODTOOLS_TELEMETRY_FILE="$events"
row='^{"ts":[0-9]*,"tool":"bshim","cmd":"%s-fallback","project":"%s","us":[0-9]*,"rss_kb":[1-9][0-9]*,"out_bytes":0,"est_tokens":0,"exit":%s}$'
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
falls git repo 0 log --grep=PRIVATE; falls git repo 0 rev-parse --verify no-such-PRIVATE; (cd d && falls git repo 0 status)
# The shim waits for a call with bytes that are not UTF-8, so the row holds the real exit status.
falls git repo 128 rev-parse "$bad"
for v in BGIT_OFF BLOODTOOLS_SHIMS_OFF; do export "$v=1"; falls git repo 0 status; unset "$v"; done
cd "$tmp/src"
falls rg src 0 'need.e|PRIVATE' sub/f.txt; falls rg src 0 absent-PRIVATE sub/f.txt; falls rg src 0 'top needle' .
export BCODE_OFF=1; falls rg src 0 needle sub/f.txt; unset BCODE_OFF
cd "$tmp/py"
falls pytest py 0 -k PRIVATE; export BTEST_OFF=1; falls pytest py 0 test_ok.py; unset BTEST_OFF
printf '[pytest]\naddopts = -q\n' > pytest.ini; falls pytest py 0 test_ok.py; rm pytest.ini
mv "$tmp/bin/btest" "$tmp/btest.kept"; printf '#!/bin/sh\nexit 78\n' > "$tmp/bin/btest"; chmod +x "$tmp/bin/btest"
falls pytest py 0 test_ok.py; mv "$tmp/btest.kept" "$tmp/bin/btest"
# Blood logs its own hits.
cd "$repo"; same bgit git status --porcelain; cd "$tmp/src"; same bcode rg needle sub/f.txt; cd "$tmp/py"; py btest 0 test_ok.py
[ ! -e "$events" ] || ! grep -q bshim "$events" || die "a hit wrote a bshim row"; ok
rm -f "$events"
cd "$repo"
for v in BLOODTOOLS_TELEMETRY=0 BLOODTOOLS_NO_TELEMETRY=1; do
  export "${v?}"; same git git log -n 1; same pytest pytest -k x; same rg rg need.e "$tmp/src/sub/f.txt"
  [ ! -e "$events" ] || die "$v wrote a row"; ok
  unset "${v%%=*}"
done
# A log that cannot be written changes nothing.
export BLOODTOOLS_TELEMETRY_FILE="$tmp"; same git git log -n 1; export BLOODTOOLS_TELEMETRY_FILE="$events"
echo "PASS telemetry"

now=$(date +%s)
blood_row() { printf '{"ts":%s,"tool":"%s","cmd":"%s","project":"repo","us":9000,"rss_kb":2048,"out_bytes":4,"est_tokens":1,"exit":0}\n' "$now" "$1" "$2" >> "$events"; }
blood_row bgit log; blood_row bgit log; blood_row bgit log; blood_row btest pytest; blood_row bcode read
stats() { BLOODTOOLS_TELEMETRY=0 "$hub" stats --file "$events" "$@"; }
stats > "$tmp/before"; ! grep -q Shims "$tmp/before" || die "stats shows shims without fallbacks"; ok
! stats --json | grep -q shims || die "stats --json shows shims without fallbacks"; ok
PATH="$shims:$plain" git log -n 1 > /dev/null
for _ in 1 2 3; do PATH="$shims:$plain" rg need.e "$tmp/src/sub/f.txt" > /dev/null; done
stats | tail -1 | grep -Fqx 'Shims: git 3 Blood / 1 fallback (75%) · pytest 1 Blood / 0 fallback (100%) · rg 1 Blood / 3 fallback (25%)' || die "stats: $(stats)"; ok
stats --json | grep -Fq '"shims":[{"name":"git","blood_tool":"bgit","blood_calls":3,"fallback_calls":1,"hit_rate_pct":75' || die "stats --json: $(stats --json)"; ok
stats --json | grep -Fq '{"name":"rg","blood_tool":"bcode","blood_calls":1,"fallback_calls":3,"hit_rate_pct":25' || die "stats --json: $(stats --json)"; ok
unset BLOODTOOLS_TELEMETRY_FILE; export BLOODTOOLS_TELEMETRY=0
echo "PASS stats"

rm "$shims/git"; ln -s /usr/bin/env "$shims/git"; echo keep > "$shims/keep"
"$hub" shims disable --dir "$shims" --json > "$tmp/state"
grep -q '"removed":\["pytest","rg"\],"left":\["git"\]' "$tmp/state" && [ -L "$shims/git" ] && [ -f "$shims/keep" ] && [ ! -e "$shims/rg" ] || die "disable: $(cat "$tmp/state")"; ok
"$hub" shims disable --dir "$tmp/none" | grep -q 'No shims'; ok
[ ! -e "$HOME/.local" ] || die "the default directory was touched"; ok
echo "PASS disable. $checks checks"
