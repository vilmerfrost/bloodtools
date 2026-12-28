#!/bin/sh
# Run from the repository root. No network or existing installation required.
set -eu
cmp install.sh docs/install.sh
sh -n install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/mock" "$tmp/tools"
export ASSET="$tmp/asset"
export PATH="$tmp/mock:$PATH"
unset BLOODTOOLS_SHA256

cat > "$tmp/mock/curl" <<'EOF'
#!/bin/sh
set -eu
# Pinned installs must not consult the release checksum file.
case "$2" in */SHA256SUMS) exit 2 ;; esac
cp "$ASSET" "$4"
EOF
chmod +x "$tmp/mock/curl"

digest() {
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$ASSET" | awk '{print toupper($1)}'
  else
    sha256sum "$ASSET" | awk '{print toupper($1)}'
  fi
}

reject_pin() {
  if sh install.sh --prefix "$tmp/rejected" --sha256 "$1" > "$tmp/log" 2>&1; then
    exit 1
  fi
  grep -q "$2" "$tmp/log"
  test ! -e "$tmp/rejected"
}

reject_pin '' '64 hex'
reject_pin abc '64 hex'
reject_pin "$(printf '%064d' 0 | tr 0 g)" '64 hex'
printf 'invalid archive' > "$ASSET"
reject_pin "$(printf '%064d' 0)" 'SHA-256 mismatch'

# Like the real runtime, this one starts anywhere but imports only with stdlib/ beside it.
cat > "$tmp/tools/bpython" <<'EOF'
#!/bin/sh
case "$*" in *'import json'*) test -d "$(dirname "$0")/stdlib/json" || exit 1 ;; esac
echo runtime
EOF
chmod +x "$tmp/tools/bpython"
mkdir -p "$tmp/tools/stdlib/json"
touch "$tmp/tools/stdlib/os.py" "$tmp/tools/stdlib/json/__init__.py"
printf '#!/bin/sh\necho hub\n' > "$tmp/tools/bloodtools"
tar -czf "$ASSET" -C "$tmp/tools" bloodtools bpython stdlib
BLOODTOOLS_SHA256=$(digest) sh install.sh --prefix "$tmp/archive" --with-bpython > "$tmp/log"
test "$("$tmp/archive/bpython")" = runtime
test -f "$tmp/archive/stdlib/json/__init__.py"
grep -q 'import check passed' "$tmp/log"

# Reinstalling replaces its own stdlib/ and leaves no staging directories.
touch "$tmp/archive/stdlib/stale.py"
sh install.sh --sha256 "$(digest)" --prefix "$tmp/archive" --with-bpython > /dev/null
test ! -e "$tmp/archive/stdlib/stale.py"
test "$(find "$tmp/archive" -maxdepth 1 -name 'stdlib*' | wc -l | tr -d ' ')" = 1

# An unrelated stdlib/ in the prefix is never replaced.
mkdir -p "$tmp/foreign/stdlib"
touch "$tmp/foreign/stdlib/mine"
if sh install.sh --sha256 "$(digest)" --prefix "$tmp/foreign" --with-bpython > "$tmp/log" 2>&1; then
  exit 1
fi
grep -q 'not a Python standard library' "$tmp/log"
test -f "$tmp/foreign/stdlib/mine"

# An archive without stdlib/ counts as having no runtime.
tar -czf "$ASSET" -C "$tmp/tools" bloodtools bpython
sh install.sh --sha256 "$(digest)" --prefix "$tmp/no-stdlib" --with-bpython 2> "$tmp/log" > /dev/null
test ! -e "$tmp/no-stdlib/bpython"
grep -q -- '--from-source --with-bpython' "$tmp/log"

# A runtime that still cannot import is an error, not a success.
mkdir "$tmp/unusable-tools"
cp -R "$tmp/tools/." "$tmp/unusable-tools"
printf '#!/bin/sh\nexit 1\n' > "$tmp/unusable-tools/bpython"
tar -czf "$ASSET" -C "$tmp/unusable-tools" bloodtools bpython stdlib
if sh install.sh --sha256 "$(digest)" --prefix "$tmp/unusable" --with-bpython > "$tmp/log" 2>&1; then
  exit 1
fi
grep -q "cannot run 'import json'" "$tmp/log"

printf '#!/bin/sh\necho "[PASS] bpython 1 B"\n' > "$ASSET"
BLOODTOOLS_SHA256=invalid sh install.sh --sha256 "$(digest)" --single-file --with-bpython --prefix "$tmp/bundle"
test -L "$tmp/bundle/bpython"
printf '#!/bin/sh\necho "[PASS] btest 1 B"\n' > "$ASSET"
sh install.sh --sha256 "$(digest)" --single-file --with-bpython --prefix "$tmp/missing" 2> "$tmp/log"
test ! -L "$tmp/missing/bpython"
grep -q -- '--from-source --with-bpython' "$tmp/log"

# A bundled runtime that cannot import never replaces the bpython already in the prefix.
printf '#!/bin/sh\ncase "$*" in *json*) exit 1 ;; esac\necho "[PASS] bpython 1 B"\n' > "$ASSET"
sh install.sh --sha256 "$(digest)" --single-file --with-bpython --prefix "$tmp/archive" > /dev/null 2>&1
test ! -L "$tmp/archive/bpython"
test "$("$tmp/archive/bpython")" = runtime

# Source builds copy stdlib/ too, and keep bpython outside the single-file bundle.
cat > "$tmp/mock/git" <<'EOF'
#!/bin/sh
set -eu
[ "$1" = clone ] || exit 0
for dest in "$@"; do :; done
mkdir -p "$dest/.git"
case "$dest" in
  */bloodtools) mkdir -p "$dest/cli" && touch "$dest/cli/package.blood" ;;
  */bpython) cp -R "$MOCK_TOOLS/stdlib" "$dest/stdlib" ;;
esac
EOF
cat > "$tmp/mock/blood" <<'EOF'
#!/bin/sh
set -eu
for out in "$@"; do :; done
case "$out" in
  */bpython.tmp.*) cp "$MOCK_TOOLS/bpython" "$out" ;;
  *) printf '#!/bin/sh\nexit 0\n' > "$out" ;;
esac
EOF
chmod +x "$tmp/mock/git" "$tmp/mock/blood"
export MOCK_TOOLS="$tmp/tools"
source_install() {
  SRC_DIR="$tmp/src" sh install.sh --from-source --with-bpython --tool bmerge --prefix "$@" > "$tmp/log" 2>&1
  test -f "$1/stdlib/os.py"
  test ! -L "$1/bpython"
  grep -q 'import check passed' "$tmp/log"
}
source_install "$tmp/source"
source_install "$tmp/source-bundle" --single-file
test -L "$tmp/source-bundle/bmerge"
echo 'PASS installer pinning and optional runtime'
