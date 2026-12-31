#!/bin/sh
# Compares grep, rg and git behind the shims with the real tools over a matrix of flags, patterns and files.
# shims_e2e.sh calls it. Alone: BLOODTOOLS_BIN=./bloodtools ./shims_parity.sh [grep|rg|git [SHARD/COUNT]]
# With 'live', replay read-only agent queries in the bloodtools checkout, keeping HOME and Git settings.
# Without arguments the parts run side by side. PARITY_LOG=FILE lists the calls that Blood left.
# Needs bgit 2.8.0 for git, and rg for rg. Everything happens in a temporary directory.
set -eu
tmp=
pids=
cleanup() {
  trap '' INT TERM
  trap - EXIT
  if [ -n "$pids" ]; then
    # shellcheck disable=SC2086
    kill -TERM $pids 2> /dev/null || true
  fi
  if command -v pkill > /dev/null 2>&1; then
    pkill -TERM -P "$$" 2> /dev/null || true
  fi
  wait 2> /dev/null || true
  if [ -n "$tmp" ]; then
    rm -rf "$tmp" 2> /dev/null || { sleep 0.1 2> /dev/null || sleep 1; rm -rf "$tmp"; }
  fi
}
trap cleanup EXIT
trap 'cleanup; exit 130' INT
trap 'cleanup; exit 143' TERM
cd "$(dirname "$0")"
here=$(pwd -P)
tmp_root=${TMPDIR:-/tmp}
tmp=$(cd "$(mktemp -d "${tmp_root%/}/btools-parity.XXXXXX")" && pwd -P)
case "${BLOODTOOLS_BIN:-./bloodtools}" in /*) hub=$BLOODTOOLS_BIN ;; *) hub="$here/${BLOODTOOLS_BIN:-bloodtools}" ;; esac
if [ "$#" = 0 ]; then
  export BLOODTOOLS_BIN="$hub"
  mkdir "$tmp/workers"
  code=0
  # Eight parts at once keep eight processors busy at most. A smaller machine gets four and four.
  set -- 'grep:1/2 grep:2/2 rg:1/1 git:1/5 git:2/5 git:3/5 git:4/5 git:5/5'
  [ "$(getconf _NPROCESSORS_ONLN)" -ge 10 ] || set -- 'grep:1/2 grep:2/2 rg:1/1 git:1/5' 'git:2/5 git:3/5 git:4/5 git:5/5'
  for batch in "$@"; do
    pids=
    for part in $batch; do
      TMPDIR="$tmp/workers" "$here/shims_parity.sh" "${part%%:*}" "${part#*:}" > "$tmp/$(echo "$part" | tr ':/' '--')" 2>&1 &
      pids="$pids $!"
    done
    for pid in $pids; do wait "$pid" || code=1; done
    pids=
  done
  cat "$tmp"/*-*
  if [ "$code" = 0 ]; then
    awk '/^PASS git / { calls += $4; answered += $9 }
         /^PASS / { total += $4 }
         END {
           if (!calls || total < 13000) exit 1
           printf "Parity: %d calls equal. Git: %d/%d answered by Blood (%.2f%%)\n", total, answered, calls, 100*answered/calls
           if (100*answered < 90*calls) exit 1
         }' "$tmp"/*-* || code=1
  fi
  exit "$code"
fi
mkdir "$tmp/bin" "$tmp/home" "$tmp/t"
cp "$hub" "$tmp/bin/bloodtools"
if command -v bgit > /dev/null; then ln -s "$(command -v bgit)" "$tmp/bin/bgit"; fi
"$tmp/bin/bloodtools" shims enable --dir "$tmp/shims" > /dev/null
if [ "$1" = live ]; then
  stock=$PATH
  export BLOODTOOLS_TELEMETRY=1 BLOODTOOLS_TELEMETRY_FILE="$tmp/events"
  unset BLOODTOOLS_NO_TELEMETRY BLOODTOOLS_SHIM_RECEIPT
else
unset BLOODTOOLS_SHIM_RECEIPT GREP_OPTIONS GREP_COLORS RIPGREP_CONFIG_PATH BLOODTOOLS_SHIMS_OFF BGIT_OFF BCODE_OFF BLOODTOOLS_SHIM_DEPTH BLOODTOOLS_NO_TELEMETRY XDG_CONFIG_HOME \
  BLOODTOOLS_SHIM_GIT BLOODTOOLS_SHIM_GREP BLOODTOOLS_SHIM_GREP_DIRS BLOODTOOLS_SHIM_RG_DIRS || true
for v in $(env | sed -n 's/^\(GIT_[A-Z_]*\)=.*/\1/p'); do unset "$v"; done
stock=$PATH
export HOME="$tmp/home" TMPDIR="$tmp/t" BLOODTOOLS_TELEMETRY=1 BLOODTOOLS_TELEMETRY_FILE="$tmp/events"
fi
only=$1
shard=${2:-1/1}
turn=0
cases=0
input=/dev/null

fail() { echo "FAIL $*" >&2; exit 1; }
case "$(readlink "$(command -v "$only")" || true)" in *bloodtools*) fail "$only on PATH is a shim itself, so there is nothing to compare with" ;; esac

# both TOOL ARGS...: the same bytes on both streams and the same exit status. $input is standard input, $piped sends it through a pipe.
piped=
both() {
  turn=$((turn + 1))
  [ "$((turn % ${shard#*/} + 1))" = "${shard%/*}" ] || return 0
  a=0; b=0
  if [ -n "$piped" ]; then
    cat "$input" | "$@" > "$tmp/a.out" 2> "$tmp/a.err" || a=$?
    cat "$input" | PATH="$tmp/shims:$stock" "$@" > "$tmp/b.out" 2> "$tmp/b.err" || b=$?
  else
    "$@" > "$tmp/a.out" 2> "$tmp/a.err" < "$input" || a=$?
    PATH="$tmp/shims:$stock" "$@" > "$tmp/b.out" 2> "$tmp/b.err" < "$input" || b=$?
  fi
  # Two empty files need no program to compare them.
  same=yes
  for stream in out err; do
    if [ -s "$tmp/a.$stream" ] || [ -s "$tmp/b.$stream" ]; then cmp -s "$tmp/a.$stream" "$tmp/b.$stream" || same=; fi
  done
  if [ "$a" != "$b" ] || [ -z "$same" ]; then
    printf ' [%s]' "$@" >&2
    printf '\n in %s, input %s %s: exit %s, expected %s\n' "$(pwd)" "$input" "$piped" "$b" "$a" >&2
    diff "$tmp/a.out" "$tmp/b.out" | head -20 >&2 || true
    diff "$tmp/a.err" "$tmp/b.err" | head -5 >&2 || true
    fail "$1 differs"
  fi
  [ -z "${PARITY_LOG:-}" ] || ! tail -1 "$tmp/events" | command grep -q bshim || echo "${PWD##*/} [$input $piped] $*" >> "$PARITY_LOG"
  cases=$((cases + 1))
}

# answered TOOL MINIMUM: prints the share that Blood answered, and fails below the minimum.
answered() {
  fell=$(grep -c "\"cmd\":\"$1-fallback" "$tmp/events" || true)
  share=$(((cases - fell) * 100 / cases))
  echo "PASS $1 $shard: $cases calls equal, Blood answered $((cases - fell)) ($share%)"
  [ "$share" -ge "$2" ] || fail "Blood answered only $share% of the $1 calls, expected $2%"
  rm -f "$tmp/events"; cases=0
}

if [ "$only" = live ]; then
  cd "$here/.."
  [ -d .git ] || fail 'live replay needs the main bloodtools checkout'
  case "$(readlink "$(command -v git)" || true)" in *bloodtools*) fail 'put stock Git first' ;; esac
  # Each pattern counts once. Keep stock-only queries in the denominator.
  set -f
  for query in 'status' 'status --porcelain=v1 -z' 'status -sb' 'status -su' 'status -sz' 'status -sbz' 'status -suno' \
    'ls-files' 'ls-files -z -- cli' 'ls-files -o --exclude-standard' 'ls-files -m' 'ls-files -s -- cli/package.blood' 'ls-files --error-unmatch README.md' \
    'worktree list' 'worktree list --porcelain' 'branch --show-current' 'symbolic-ref --short HEAD' \
    'for-each-ref --format=%(refname:short) refs/heads' 'for-each-ref --sort=-committerdate --count=5 --format=%(objectname:short)' \
    'rev-parse HEAD' 'rev-parse --show-toplevel' 'rev-parse --is-bare-repository' 'rev-parse --show-cdup' 'rev-parse --show-prefix' \
    'rev-parse --git-path index' 'rev-parse --symbolic-full-name HEAD' 'rev-parse --abbrev-ref=strict HEAD' 'rev-parse --short=12 HEAD' 'rev-parse --verify -q HEAD' \
    'config --get-all core.bare' 'config --local --get-regexp ^core.filemode' 'config --bool core.bare' \
    'diff --name-only' 'diff --stat --cached' 'diff cli/main.blood cli/catalog.blood' 'diff --check' 'merge-base HEAD main' \
    'show --no-patch --format=%H HEAD' 'log -1 --oneline' 'cat-file -t HEAD' 'rev-list --count HEAD' 'ls-tree --name-only HEAD'; do
    # shellcheck disable=SC2086
    both git $query
  done
  set +f
  rows=$(grep -Ec '"tool":"(bshim|bgit)"' "$tmp/events")
  [ "$rows" = "$cases" ] || fail "expected $cases receipts, got $rows"
  answered git 85
  exit 0
fi

if [ "$only" = grep ] || [ "$only" = rg ]; then
  mkdir "$tmp/text"; cd "$tmp/text"
  printf 'alpha beta\nfoo bar\nFOO foo\n\nfoobar foo_bar foo-bar\na.b a+b (x) [y] {z}\n\ttab and  spaces\nbeta alpha beta\n12 345 6\nlast foo\n' > words
  printf 'one\ntwo foo\nthree' > noeol
  : > empty
  printf '\n\n\n' > blank
  awk 'BEGIN { for (i = 0; i < 400; i++) print "line " i (i % 37 == 0 ? " foo" : "") }' > long
  printf 'sm\303\266rg\303\245s foo\nplain foo\n\303\205NGSTR\303\226M\n' > utf8
  printf 'foo\r\nbar\r\n' > crlf
  printf 'foo\000bar\nfoo\n' > nul
  printf 'foo \377 bar\nfoo\n' > latin
  mkdir dir; printf 'foo\n' > dir/leaf
fi

if [ "$only" = grep ]; then
  for locale in C "${PARITY_LOCALE:-en_US.UTF-8}"; do
    export LC_ALL="$locale"
    for flags in '' -n -i -v -c -l -L -q -o -w -x -h -H -s -in -vn -vc -wn -xi -on -oi -E -F -G -En -Fi -Ew -Fx -Fo -Eo -m1 '-m 2 -n' -A1 '-B 1 -n' -C1 -2 '-A1 -B2 -n' -cv -lv -Lv -qv -ic -Hn -hn -Hc -on\ -H \
      --count --line-number --invert-match --quiet --context=1 --max-count=1 --only-matching '--color=never -n' '--color=auto'; do
      for pattern in foo 'fo*' '^foo' 'foo$' 'a.b' 'a\.b' '[a-c]' '[^a-z ]' '[[:digit:]]\{2,\}' '[[:upper:]]' 'foo\|bar' 'foo|bar' '(x)' 'x\{1\}' '^$' '' zzz '\bfoo' '\<foo\>' '\w' 'a+b' 'o\{2\}' 'b.*a' '.' '*a'; do
        # shellcheck disable=SC2086
        both grep $flags -e "$pattern" words
      done
      for file in noeol empty blank long utf8 crlf nul latin dir missing; do
        # shellcheck disable=SC2086
        both grep $flags foo "$file"
      done
      # shellcheck disable=SC2086
      both grep $flags foo words noeol empty long
      # shellcheck disable=SC2086
      both grep $flags -e foo -e beta words
      for file in words noeol empty blank long utf8 latin; do
        input=$file
        # shellcheck disable=SC2086
        both grep $flags foo
        piped=yes
        # shellcheck disable=SC2086
        both grep $flags foo
        piped=
        input=/dev/null
      done
    done
    for pattern in 'fo{2}' '(foo|bar)+' 'a|b|' 'x{,2}' '(' ')' '[' 'a**' '+a' '\(x\)' '(a)(b)\1' '[[:alpha:]]+ [0-9]' 'foo?$' '\.' '\-' '[a\]' '[]x]' '[^]x]' '[a-]' '[z-a]' '\d' '\s' '{' 'a{' '}' '\t' '[[.a.]]' 'å' '[å]' 'ö.g' '\' '\\' '/' '\/'; do
      for flags in -E -G -F -Eo -Go -Ei -Ev -Ew; do
        both grep "$flags" -e "$pattern" words utf8
      done
    done
    both grep -e "$(printf 'foo\nbeta')" words; both grep -F "$(printf 'foo\n\nzz')" words
    both grep foo -- words; both grep -- -b words; both grep foo words -n; both grep -r foo dir; both grep -rn foo dir/leaf; both grep -R foo dir; both grep
    both grep -P 'fo+' words; both grep -b foo words; both grep --include='*' -r foo .; both grep -n foo words dir; both grep -A x foo words
    # A word that is no UTF-8 takes another way to the real program, which names itself in its messages.
    both grep "$(printf 'foo\377')" words missing; both grep "$(printf '\377')" latin
  done
  # After an early end the position of a file is where the real program leaves it.
  for command in 'grep -q foo; cat' 'grep -m1 foo; cat' 'grep foo; cat' 'grep zzz; cat'; do input=words both sh -c "$command"; done
  # More than the memory limit goes to the real program, with every byte.
  awk 'BEGIN { for (i = 0; i < 300000; i++) print "a line that is long enough to fill the memory of the scanner " i }' > "$tmp/big"
  input="$tmp/big"; both grep -c 9; both grep 299999; piped=yes; both grep -c 9; both grep 299999
  # A surprise late in a pipe.
  cat words nul > "$tmp/late"; input="$tmp/late"; both grep foo; both grep -c foo; both grep -v foo; piped=; input=/dev/null
  # A slow producer still shows its lines while it runs.
  (yes 'a foo line that fills the buffer of the pipe' | head -300; sleep 3) | PATH="$tmp/shims:$stock" grep foo > "$tmp/slow" &
  slow=$!; sleep 2; [ -s "$tmp/slow" ] || fail "no output from a slow producer after two seconds"; wait "$slow"
  [ "$(wc -l < "$tmp/slow")" -eq 300 ] || fail "a slow producer lost lines"
  # A reader that goes away ends the search.
  code=$( (PATH="$tmp/shims:$stock" grep -n line long; echo "$?" >&2) 2>&1 > /dev/null | cat); [ "$code" = 0 ] || fail "exit $code with a reader"
  [ -z "$(ls "$tmp/t")" ] || fail "files stay in TMPDIR: $(ls "$tmp/t")"
  answered grep 55
  export LC_ALL=C
fi

if [ "$only" = rg ] && command -v rg > /dev/null; then
  for flags in '' -n -i -v -c -l -q -o -w -x -H -I -in -vn -cv -on -oi -F -Fi -m1 -A1 '-B1 -n' -C1 --no-heading '--no-heading -n' --count --color=never -N -s '-n -N'; do
    for pattern in foo 'fo*' '^foo' 'foo$' 'a.b' 'a\.b' '[a-c]' '[^a-z ]' '[[:digit:]]{2,}' 'foo|bar' '\(x\)' 'x{1}' '^$' zzz '\bfoo' '\w+' '\d+' '\s' 'b.*a' '.' '(?:foo)+' '[\w.]+' '(' 'a{' '\/' '\-' '(?i)foo' 'fo+?' 'å' 'foo|foobar' 'fo|foo' '(a|al)(pha)?' 'fo?o?' 'foo_?' 'b?a'; do
      # shellcheck disable=SC2086
      both rg $flags -e "$pattern" words
    done
    # shellcheck disable=SC2086
    both rg $flags -e fo -e foo -e beta words
    for file in noeol empty blank long utf8 crlf nul latin dir missing; do
      # shellcheck disable=SC2086
      both rg $flags foo "$file"
    done
    for file in words noeol empty long utf8 latin; do
      input=$file; piped=yes
      # shellcheck disable=SC2086
      both rg $flags foo
      # shellcheck disable=SC2086
      both rg $flags foo -
      piped=; input=/dev/null
    done
  done
  answered rg 55
fi

if [ "$only" = git ] && command -v bgit > /dev/null; then
  [ "$(bgit --version)" = "bgit 2.8.0" ] || fail "stage bgit 2.8.0 on PATH"
  mkdir "$tmp/git"; cd "$tmp/git"
  printf '[user]\n\tname = Example\n\temail = example@example.invalid\n[init]\n\tdefaultBranch = main\n[advice]\n\tstatusHints = true\n' > "$HOME/.gitconfig"
  git init -q up; cd up; echo a > a; echo b > 'with space'; printf 'c\n' > "$(printf 'sm\303\266r')"; mkdir sub; echo d > sub/d; echo t > '-odd'
  git add .; git commit -qm one; git tag v1; git tag -a v2 -m two; cd ..
  git clone -q up work 2> /dev/null; cd work
  git config branch.main.description text; git config alias.st status; git config --add demo.multi 1; git config --add demo.multi 2; git config demo.flag yes; git config demo.size 2k
  echo x >> a; echo new > new; mkdir folder; echo n > folder/n; echo e >> sub/d; git add sub/d; git commit -qm two -- sub/d; git branch topic HEAD~1; git branch other
  git checkout -q topic; echo y > y; git add y; git commit -qm three; git checkout -q main; echo staged > staged; git add staged; git mv 'with space' moved
  git worktree add -q ../linked topic
  cd "$tmp/git"; git init -q unborn; git init -q --bare bare.git; mkdir plain
  git clone -q work detached 2> /dev/null; git -C detached checkout -q --detach; echo z > "detached/$(printf '\303\245')"
  cp -R work conflict; (cd conflict; git reset -q --hard; git checkout -qb left; echo l > a; git commit -qam l; git checkout -qb right HEAD~1; echo r > a; git commit -qam r; git merge -q left > /dev/null 2>&1 || true)
  questions() {
    for o in '' '--no-optional-locks' '-c core.quotepath=false' '--no-pager -c color.ui=never' '-c core.quotePath=true'; do
      for q in 'status' 'status --porcelain' 'status --porcelain=v1' 'status -s' 'status --short --branch' 'status -sb' 'status -z' 'status --porcelain -b' 'status --porcelain -z -b' 'status --porcelain -uno' 'status --porcelain -uall' \
        'status -s --no-renames' 'status --porcelain --no-renames -uall' 'status --porcelain --ignore-submodules=all' 'status --porcelain --untracked-files=normal' 'diff --name-only' 'diff --name-only --cached' 'diff --name-only HEAD~1' 'diff --name-only --no-renames HEAD' \
        'ls-files' 'ls-files -z' 'ls-files --cached' 'ls-files sub' 'ls-files -- a sub' 'ls-files --error-unmatch a' 'ls-files --error-unmatch nothing' 'ls-files *' \
        'rev-parse HEAD' 'rev-parse --short HEAD' 'rev-parse --show-toplevel' 'rev-parse --git-dir' 'rev-parse --git-common-dir' 'rev-parse --absolute-git-dir' 'rev-parse --abbrev-ref HEAD' 'rev-parse --git-path hooks' 'rev-parse --is-inside-work-tree' \
        'rev-parse --verify topic' 'rev-parse --verify -q nothing' 'rev-parse --symbolic-full-name @{u}' 'rev-parse --abbrev-ref main@{upstream}' 'rev-parse --show-superproject-working-tree' 'rev-parse --is-bare-repository' 'rev-parse nothing' \
        'merge-base main topic' 'merge-base --all main topic' 'merge-base --is-ancestor topic main' 'merge-base --is-ancestor HEAD~1 HEAD' 'merge-base main nothing' \
        'symbolic-ref HEAD' 'symbolic-ref --short HEAD' 'symbolic-ref -q HEAD' 'symbolic-ref --short -q HEAD' 'symbolic-ref nothing' 'symbolic-ref refs/remotes/origin/HEAD' \
        'for-each-ref' 'for-each-ref refs/heads' 'for-each-ref --format=%(refname:short) refs/heads' 'for-each-ref --format=%(refname:short)%0a%(objectname:short) refs/tags' 'for-each-ref --count=1 --sort=-refname' 'for-each-ref --format=%(upstream:short) refs/heads' 'for-each-ref --sort=-creatordate --format=%(refname)' \
        'remote' 'remote -v' 'remote get-url origin' 'remote get-url --push origin' 'remote get-url nothing' 'branch --show-current'; do
        # shellcheck disable=SC2086
        both git $o $q
      done
    done
    for q in 'user.name' '--get user.name' '--get user.missing' '--get-all demo.multi' 'demo.multi' '--bool demo.flag' '--get --bool demo.flag' '--type=bool --get demo.flag' '--int demo.size' '--bool user.name' '--list' '-l' '--local --list' '--global --list' '--local user.name' '--global user.name' \
      '--get-regexp ^demo' '--get-regexp ^nothing' '-z --list' '-z --get demo.flag' '--default fallback --get user.missing' '--get remote.origin.url' '--get core.bare' '--get branch.main.merge' '--get alias.st' '--show-origin --get user.name' '--get nothing'; do
      # shellcheck disable=SC2086
      both git config $q
    done
  }
  set -f
  for place in work work/sub up linked linked/sub unborn bare.git plain detached conflict work/.git; do cd "$tmp/git/$place"; questions; done
  cd "$tmp/git"; both git -C work status --porcelain; both git -C work/sub ls-files; both git -C work -C sub rev-parse --show-prefix; both git -C missing status --porcelain; both git -C missing -C /tmp rev-parse HEAD
  set +f
  # A setting in the file of the user, where a format for scripts may ignore it and `git status` may not.
  for setting in 'status.short true' 'status.showUntrackedFiles no' 'status.branch true' 'status.renames false' 'status.relativePaths false' 'status.aheadBehind false' 'core.quotePath false' 'color.ui always' 'color.ui auto' 'color.status always' 'color.status auto' 'diff.renames copies' \
    'diff.algorithm patience' 'diff.noprefix true' 'advice.statusHints false' 'column.ui always' 'status.submoduleSummary true' 'diff.orderFile /dev/null' 'status.showStash true'; do
    # shellcheck disable=SC2086
    git config --global $setting
    for place in work work/sub detached; do
      cd "$tmp/git/$place"
      for q in 'status' 'status --porcelain' 'status --porcelain -b' 'status -s' 'status -sb' 'status -z' 'status --porcelain -uall --no-renames' 'diff --name-only' 'diff --name-only --cached' 'diff --name-only --no-renames HEAD' 'ls-files' 'branch --show-current' 'for-each-ref' "config ${setting%% *}"; do
        # shellcheck disable=SC2086
        both git $q
      done
    done
    git config --global --unset "${setting%% *}"
  done
  # Exercise the native forms on dirty, linked, unmerged, unborn and detached trees.
  for place in work work/sub up linked linked/sub unborn detached conflict; do
    cd "$tmp/git/$place"
    for flags in -c --cached -o --others -m --modified -d --deleted -s --stage -u --unmerged -z --full-name '-oi --exclude-standard' '--ignored --cached --exclude-standard' '-coz --exclude-standard' '-md' '-sz'; do
      both git ls-files $flags
      for path in . a sub '*' '*.txt'; do both git ls-files $flags -- "$path"; done
    done
    # Every supported field on branches, tags and remotes, including ties,
    # peeled dates, detached HEAD and short names under more than one ref.
    for fmt in refname refname:short refname:lstrip=2 objectname objectname:short objecttype HEAD subject upstream upstream:short upstream:track upstream:trackshort authorname authoremail committername committeremail taggername taggeremail; do
      for order in refname -refname objectname -authordate -committerdate -creatordate taggerdate; do
        both git for-each-ref --count=2 --sort=refname --sort="$order" "--format=%($fmt)" refs/heads
        both git for-each-ref --sort="$order" "--format=%($fmt)" 'refs/tags/*'
        both git for-each-ref --sort="$order" "--format=%(refname)%00%($fmt)" refs/remotes refs/heads
      done
    done
    for field in committerdate authordate taggerdate creatordate; do
      for style in iso8601 iso-strict short unix raw; do
        both git for-each-ref "--format=%(refname)%09%($field:$style)" --sort="-$field"
      done
    done
    both git for-each-ref '--format=%(unknown)'
    for f in -sb -su -sz -sbz -suno -sunormal -suall; do both git status "$f"; done
    both git rev-parse --abbrev-ref=strict HEAD
    both git rev-parse --verify -q HEAD
    both git rev-parse --show-cdup --show-prefix --git-path index
    both git worktree list
    both git worktree list --porcelain
  done
  cd "$tmp/git/work"
  both git diff a sub/d
  git worktree lock ../linked
  both git worktree list --porcelain
  git worktree unlock ../linked
  # Histories with distinct file types exercise presentation, quoting, counters,
  # path filtering, revision selection and configuration precedence together.
  cd "$tmp/git"
  git init -q history
  cd history
  mkdir src
  printf 'one\ntwo\nthree\n' > src/text
  printf 'one\n' > 'space here'
  printf 'base\n' > café
  git add .
  git commit -qm base
  git tag base
  printf 'four\nfive\n' >> src/text
  git commit -qam append
  printf 'changed\n' > 'space here'
  git commit -qam replace
  echo 'extra' > src/new
  git add src/new
  git commit -qm 'add a file' -m 'body'
  echo 'edited' >> src/new
  echo 'unstaged' >> src/text
  git add src/new
  git branch snapshot HEAD~1
  for place in . src; do
    for rev in HEAD HEAD~1 HEAD~2 base snapshot; do
      for mode in --name-only --name-status --stat --numstat --check; do
        for to in HEAD snapshot base; do
          for dots in .. ...; do
            for path in . text src 'space here' café; do
              both git -C . -C "$place" diff "$mode" "$rev$dots$to" -- "$path"
            done
            both git -C . -C "$place" diff "$mode" "$rev$dots$to"
          done
        done
        both git -C . -C "$place" diff "$mode" --cached "$rev"
        both git -C . -C "$place" diff "$mode" "$rev"
      done
      for key in --short --short=4 --short=12 --short=40 --verify --abbrev-ref --symbolic-full-name; do
        both git -C . -C "$place" rev-parse "$key" "$rev"
      done
      for path in src/text 'space here' café; do both git -C . -C "$place" show "$rev:$path"; done
    done
  done
  # Resolve mixed metadata and revisions in one process. A failing suffix must
  # preserve earlier output and diagnostics in order, even under stacked -C.
  for place in history history/src work work/sub linked linked/sub detached up; do
    for first in --show-toplevel --show-prefix --git-dir --git-common-dir --is-bare-repository --is-inside-work-tree --show-cdup --absolute-git-dir; do
      for second in --git-dir --git-common-dir --show-prefix --is-inside-git-dir --is-inside-work-tree --show-toplevel --is-bare-repository --show-cdup; do
        for rev in HEAD HEAD~0 HEAD~1 HEAD~2 main; do
          both git -C "$tmp/git" -C "$place" rev-parse "$first" "$second" "$rev"
          both git -C "$tmp/git" -C "$place" rev-parse "$first" "$rev" "$second" HEAD
        done
      done
    done
  done
  # Untracked, staged, mixed and clean trees with spaces and non-ASCII names.
  for state in mixed staged clean untracked; do
    case $state in
      staged) git add -u ;;
      clean) git commit -qm staged ;;
      untracked) mkdir src/later; echo hello > 'src/later/café space' ;;
    esac
    for place in . src; do
      for format in -s --short --porcelain --porcelain=v1; do
        for branch in '' -b; do
          for nul in '' -z; do
            for untracked in -uno -unormal -uall; do
              for extra in '' --no-renames --ignore-submodules=all; do
                # shellcheck disable=SC2086
                both git -C . -C "$place" status "$format" $branch $nul "$untracked" $extra
              done
            done
          done
        done
      done
    done
  done
  # Check the configuration scopes with and without a linked worktree.
  # A null-delimited regexp uses a newline between key and value.
  for place in work work/sub linked linked/sub detached up history history/src; do
    for scope in --local --global --worktree; do
      for sep in '' -z; do
        both git -C "$tmp/git/$place" config "$scope" $sep --list
        for pattern in '^core\.' '^user\.' '^demo\.' '^branch\.' '^missing\.'; do
          both git -C "$tmp/git/$place" config "$scope" $sep --get-regexp "$pattern"
        done
        for key in core.bare core.filemode demo.flag; do
          both git -C "$tmp/git/$place" config "$scope" $sep --bool --get-all "$key"
          both git -C "$tmp/git/$place" config "$scope" $sep --bool --default true --get "$key"
        done
      done
    done
  done
  # Config precedence when the caller identifies the system file. Include
  # inherited values, missing keys and the format of multiple matching names.
  printf '[demo]\n\tmulti = 0\n\tflag = no\n' > "$tmp/system"
  export GIT_CONFIG_SYSTEM="$tmp/system"
  for place in work work/sub linked linked/sub detached up history history/src; do
    for sep in '' -z; do
      for scope in '' --system; do
        both git -C "$tmp/git/$place" config $scope $sep --list
        for pattern in '^demo' '^core' '^user' '^missing'; do
          both git -C "$tmp/git/$place" config $scope $sep --get-regexp "$pattern"
        done
        for key in demo.multi demo.flag core.bare core.filemode demo.absent; do
          both git -C "$tmp/git/$place" config $scope $sep --get-all "$key"
          both git -C "$tmp/git/$place" config $scope $sep --bool --get "$key"
          both git -C "$tmp/git/$place" config $scope $sep --default false --get "$key"
        done
      done
    done
  done
  unset GIT_CONFIG_SYSTEM
  # The same keys can be supplied by a repository, an environment entry, or a quoted override.
  for value in yes no true false 0 1 4k 8m; do
    git config --add sample.value "$value"
    for source in repo count params; do
      case $source in
        count) export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=sample.value GIT_CONFIG_VALUE_0="$value" ;;
        params) export GIT_CONFIG_PARAMETERS="'sample.value'='$value'" ;;
      esac
      for key in sample.value sample.missing core.bare core.filemode; do
        for type in '' '--bool' '--int'; do
          for mode in '--get' '--get-all' '--default 1 --get'; do
            # shellcheck disable=SC2086
            both git -C . -C src config $mode $type "$key"
            # shellcheck disable=SC2086
            both git config -z $type $mode "$key"
          done
        done
      done
      both git config --list
      both git config --null --list
      unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0 GIT_CONFIG_PARAMETERS
    done
  done
  cd "$tmp/git"
  # Every revision form runs from multiple checkout layouts with stacked -C.
  cd "$tmp/git"
  for place in work work/sub up linked linked/sub detached; do
    for rev in HEAD HEAD~0 HEAD~1 main; do
      for mode in --name-only --name-status --stat --numstat --check; do
        for range in "$rev" "$rev..HEAD" "$rev...HEAD"; do
          both git -C "$place" -C . diff "$mode" "$range"
          both git -C "$place" -C . diff "$mode" "$range" -- a
        done
      done
      for mode in --stat --numstat --name-status --name-only; do both git -C "$place" -C . show "$mode" "$rev"; done
      for fmt in %H %h %s %an %ae %B; do both git -C "$place" -C . show --no-patch "--format=$fmt" "$rev"; done
      both git -C "$place" -C . show "$rev"
      both git -C "$place" -C . show "$rev:a"
      both git -C "$place" -C . rev-parse --short=10 "$rev"
      both git -C "$place" -C . rev-parse --verify "$rev"
      both git -C "$place" -C . rev-parse --show-prefix --git-common-dir --git-dir --show-toplevel "$rev"
    done
    both git -C "$place" show v2
    both git -C "$place" show --no-patch --format=%s v2
    both git -C "$place" branch --show-current
    both git -C "$place" -C . status --short
  done
  cd work
  git config url.https://fetch.invalid/.insteadOf "$tmp/git/"
  git config url.https://push.invalid/.pushInsteadOf "$tmp/git/"
  both git remote -v
  both git remote get-url origin
  both git remote get-url --push origin
  export GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=demo.multi GIT_CONFIG_VALUE_0=3
  export GIT_CONFIG_PARAMETERS="'demo.multi'='4'"
  both git config --get-all demo.multi
  both git config --list
  both git config --int demo.multi
  both git config --default false --bool --get demo.missing
  unset GIT_CONFIG_COUNT GIT_CONFIG_KEY_0 GIT_CONFIG_VALUE_0 GIT_CONFIG_PARAMETERS
  printf 'trailing  \n' >> a
  both git diff --check
  both git -c core.whitespace=-trailing-space diff --check
  both git -c diff.renames=copies diff --stat --cached
  answered git 80
fi
