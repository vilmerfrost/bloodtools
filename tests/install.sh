#!/bin/sh
# Run from the repository root. No network or existing installation required.
set -eu
sh -n install.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/mock" "$tmp/tools"
export ASSET="$tmp/asset"
export PATH="$tmp/mock:$PATH"
unset BLOODTOOLS_SHA256 BLOODTOOLS_VERSION
version=$(sed -n 's/^DEFAULT_VERSION="\(.*\)"$/\1/p' install.sh)
export version
tools="btest bview bbrain bsynth bcomp bdiff-live bmerge broute bssh bgit bcode bsap blint bguard bcloud bproxy bsandbox bedit bjq bpython bprep bprove"
test "$(sh install.sh --list-tools)" = "bloodtools $tools"
for name in $tools; do
  printf '#!/bin/sh\necho %s\n' "$name" > "$tmp/tools/$name"
done

cat > "$tmp/mock/curl" <<'EOF'
#!/bin/sh
set -eu
# Pinned installs must not consult the release checksum file.
case "$2" in */SHA256SUMS) exit 2 ;; */"$version"/bloodtools-"$version"-*) ;; *) exit 3 ;; esac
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

# Like the real runtime, this one starts anywhere but imports only with its library in ../share.
cat > "$tmp/tools/bpython" <<'EOF'
#!/bin/sh
case "$*" in *'import json'*) test -d "$(dirname "$0")/../share/bloodtools/bpython/stdlib/json" || exit 1 ;; esac
echo runtime
EOF
chmod +x "$tmp/tools/bpython"
share="$tmp/tools/share/bloodtools"
mkdir -p "$share/bpython/stdlib/json" "$share/bpython/stdlib/test"
touch "$share/bpython/stdlib/os.py" "$share/bpython/stdlib/json/__init__.py" "$share/bpython/stdlib/test/big.py"
echo 'Copyright (c) 2026 Jeff Garzik' > "$share/THIRD_PARTY_LICENSES.md"
printf '#!/bin/sh\necho hub\n' > "$tmp/tools/bloodtools"
pack_all() { tar -czf "$ASSET" -C "${1:-$tmp/tools}" bloodtools $tools share; }

# Each prefix gets a folder of its own: share/ lies beside it.
pack_all
mkdir -p "$tmp/releases/download/$version"
for platform in darwin-arm64 linux-x86_64; do
  cp "$ASSET" "$tmp/releases/download/$version/bloodtools-$version-$platform.tar.gz"
done
if sh install.sh --base-url "file://$tmp/releases" --prefix "$tmp/mirror/bin" > "$tmp/log" 2>&1; then exit 1; fi
grep -q 'requires --sha256' "$tmp/log"
sh install.sh --base-url "file://$tmp/releases/" --sha256 "$(digest)" --prefix "$tmp/mirror/bin" > /dev/null
test -x "$tmp/mirror/bin/bloodtools"
# Older archives have fewer tools and no bpython. They must still install.
tar -czf "$ASSET" -C "$tmp/tools" bloodtools ${tools% bedit bjq bpython}
mkdir -p "$tmp/releases/download/v0.6.0" "$tmp/releases/download/v0.6.7"
for platform in darwin-arm64 linux-x86_64; do
  cp "$ASSET" "$tmp/releases/download/v0.6.0/bloodtools-v0.6.0-$platform.tar.gz"
done
sh install.sh --version v0.6.0 --base-url "file://$tmp/releases" --sha256 "$(digest)" --prefix "$tmp/v060/bin" > /dev/null
test -x "$tmp/v060/bin/bsandbox"
test ! -e "$tmp/v060/bin/bedit"
tar -czf "$ASSET" -C "$tmp/tools" bloodtools ${tools% bpython}
for platform in darwin-arm64 linux-x86_64; do
  cp "$ASSET" "$tmp/releases/download/v0.6.7/bloodtools-v0.6.7-$platform.tar.gz"
done
sh install.sh --version v0.6.7 --base-url "file://$tmp/releases" --sha256 "$(digest)" --prefix "$tmp/v067/bin" --with-bpython > /dev/null 2> "$tmp/log"
grep -q 'Install v0.6.8 or later' "$tmp/log"
test -x "$tmp/v067/bin/bjq" && test ! -e "$tmp/v067/bin/bpython" && test ! -e "$tmp/v067/share"

pack_all
BLOODTOOLS_SHA256=$(digest) sh install.sh --prefix "$tmp/archive/bin" > "$tmp/log"
grep -q 'import check passed' "$tmp/log"
for name in bloodtools $tools; do
  test -x "$tmp/archive/bin/$name" && test ! -L "$tmp/archive/bin/$name" || exit 1
done
lib="$tmp/archive/share/bloodtools"
test "$("$tmp/archive/bin/bpython")" = runtime
test -f "$lib/bpython/stdlib/json/__init__.py" && test ! -e "$lib/bpython/stdlib/test" && test ! -e "$tmp/archive/bin/stdlib"
grep -q 'Jeff Garzik' "$lib/THIRD_PARTY_LICENSES.md"
sh install.sh --sha256 "$(digest)" --prefix "$tmp/subset/bin" --tool bgit --tool bcloud > /dev/null
test -x "$tmp/subset/bin/bgit"
test -x "$tmp/subset/bin/bcloud"
test ! -e "$tmp/subset/bin/bsap" && test ! -e "$tmp/subset/share"
printf 'changed' > "$tmp/subset/bin/bgit"
sh install.sh --uninstall --prefix "$tmp/subset/bin" > /dev/null
test -f "$tmp/subset/bin/bgit"
test ! -e "$tmp/subset/bin/bcloud"

# Reinstalling replaces its own library, accepts the old flag and leaves no staging folders.
touch "$lib/bpython/stdlib/stale.py"
sh install.sh --sha256 "$(digest)" --prefix "$tmp/archive/bin" --with-bpython > /dev/null
test ! -e "$lib/bpython/stdlib/stale.py"
test "$(find "$lib" -maxdepth 2 | wc -l | tr -d ' ')" = 4

# Something else in the place of the library is never replaced, and no binary changes either.
for kind in folder link; do
  mkdir -p "$tmp/foreign-$kind/share/bloodtools/bpython"
  target="$tmp/foreign-$kind/share/bloodtools/bpython/stdlib"
  if [ "$kind" = folder ]; then mkdir "$target"; touch "$target/mine"; else ln -s "$share/bpython/stdlib" "$target"; fi
  if sh install.sh --sha256 "$(digest)" --prefix "$tmp/foreign-$kind/bin" > "$tmp/log" 2>&1; then exit 1; fi
  grep -q 'not a Python standard library' "$tmp/log"
  test ! -e "$tmp/foreign-$kind/bin/bloodtools"
done
test -f "$tmp/foreign-folder/share/bloodtools/bpython/stdlib/mine" && test -L "$tmp/foreign-link/share/bloodtools/bpython/stdlib"

# An archive without the library or the notices is incomplete.
for missing in share/bloodtools/bpython/stdlib/os.py share/bloodtools/THIRD_PARTY_LICENSES.md; do
  rm -rf "$tmp/partial-tools"; mkdir "$tmp/partial-tools"; cp -R "$tmp/tools/." "$tmp/partial-tools"; rm "$tmp/partial-tools/$missing"
  pack_all "$tmp/partial-tools"
  if sh install.sh --sha256 "$(digest)" --prefix "$tmp/partial/bin" > "$tmp/log" 2>&1; then exit 1; fi
  grep -q 'not found at' "$tmp/log"
  test ! -e "$tmp/partial/bin/bloodtools"
done

# A runtime that still cannot import is an error, not a success.
mkdir "$tmp/unusable-tools"
cp -R "$tmp/tools/." "$tmp/unusable-tools"
printf '#!/bin/sh\nexit 1\n' > "$tmp/unusable-tools/bpython"
pack_all "$tmp/unusable-tools"
if sh install.sh --sha256 "$(digest)" --prefix "$tmp/unusable/bin" > "$tmp/log" 2>&1; then exit 1; fi
grep -q "cannot run 'import json'" "$tmp/log"

# A stand-in for a bundle: it proves its members and unpacks the library.
mock_bundle() {
  printf '#!/bin/sh\ncase "$1" in\nverify)\n'
  for name in $tools; do printf 'echo "[PASS] %s 1 B"\n' "$name"; done
  printf ';;\nunpack) [ "$2" = --share-only ] && [ "$3" = --share-dir ] && mkdir -p "$4" && cp -R "%s/." "$4" ;;\nesac\n' "$share"
}
mock_bundle > "$ASSET"
BLOODTOOLS_SHA256=invalid sh install.sh --sha256 "$(digest)" --single-file --prefix "$tmp/bundle/bin" > /dev/null
for name in $tools; do test "$(readlink "$tmp/bundle/bin/$name")" = bloodtools; done
test -f "$tmp/bundle/share/bloodtools/bpython/stdlib/os.py"

# Uninstall removes what it recorded, keeps what changed, and leaves other files in share/ alone.
mkdir "$tmp/bundle/share/bloodtools/shims"
mkdir "$lib/bpython/stdlib/__pycache__"; touch "$lib/bpython/stdlib/__pycache__/os.pyc"
for prefix in archive bundle; do
  sh install.sh --uninstall --prefix "$tmp/$prefix/bin" > /dev/null
  for name in bloodtools $tools; do
    test ! -e "$tmp/$prefix/bin/$name"
    test ! -L "$tmp/$prefix/bin/$name"
  done
  test ! -e "$tmp/$prefix/share/bloodtools/bpython" && test ! -e "$tmp/$prefix/share/bloodtools/THIRD_PARTY_LICENSES.md"
done
test ! -e "$lib" && test -d "$tmp/bundle/share/bloodtools/shims"
echo '# mine' >> "$tmp/mirror/share/bloodtools/bpython/stdlib/os.py"
sh install.sh --uninstall --prefix "$tmp/mirror/bin" > /dev/null
test -f "$tmp/mirror/share/bloodtools/bpython/stdlib/os.py" && test ! -e "$tmp/mirror/bin/bpython"

# Reject an incomplete release before installing the hub.
for mode in archive bundle; do
  set --
  if [ "$mode" = archive ]; then
    tar -czf "$ASSET" -C "$tmp/tools" bloodtools btest
  else
    printf '#!/bin/sh\necho "[PASS] btest 1 B"\n' > "$ASSET"
    set -- --single-file
  fi
  if sh install.sh --prefix "$tmp/incomplete/bin" --sha256 "$(digest)" "$@" > "$tmp/log" 2>&1; then exit 1; fi
  grep -q 'missing bview' "$tmp/log"
  test ! -e "$tmp/incomplete/bin/bloodtools"
done

# Source builds install the library too, also with a single-file bundle.
cat > "$tmp/mock/git" <<'EOF'
#!/bin/sh
set -eu
[ "$1" = clone ] || exit 0
for dest in "$@"; do :; done
mkdir -p "$dest/.git"
case "$dest" in
  */bloodtools) mkdir -p "$dest/cli" "$dest/bprep" "$dest/bprove" && touch "$dest/cli/package.blood" "$dest/bprep/package.blood" "$dest/bprove/package.blood" && cp "$MOCK_SHARE/THIRD_PARTY_LICENSES.md" "$dest/" ;;
  */bprep|*/bprove) exit 1 ;;
  */bpython) cp -R "$MOCK_SHARE/bpython/stdlib" "$dest/stdlib" ;;
esac
EOF
cat > "$tmp/mock/blood" <<'EOF'
#!/bin/sh
set -eu
for out in "$@"; do :; done
case "$out" in
  */bpython.tmp.*) cp "$MOCK_TOOLS/bpython" "$out" ;;
  */bloodtools) cp "$MOCK_TOOLS/packer" "$out" ;;
  *) printf '#!/bin/sh\nexit 0\n' > "$out" ;;
esac
EOF
# The hub of a source build packs its folder. The result behaves like the bundle above and like bpython.
cat > "$tmp/tools/packer" <<'EOF'
#!/bin/sh
case "$1" in
  pack) [ "$2" = --bin-dir ] && [ -x "$3/bpython" ] && [ "$4" = --share-dir ] && [ -f "$5/bpython/stdlib/os.py" ] && [ "$6" = --out ] && cp "$0" "$7" ;;
  unpack) mkdir -p "$4" && cp -R "$MOCK_SHARE/." "$4" ;;
esac
EOF
chmod +x "$tmp/mock/git" "$tmp/mock/blood" "$tmp/tools/packer"
export MOCK_TOOLS="$tmp/tools" MOCK_SHARE="$share"
source_install() {
  SRC_DIR="$tmp/src" sh install.sh --from-source --prefix "$@" > "$tmp/log" 2>&1 || { cat "$tmp/log"; exit 1; }
  test -f "$1/../share/bloodtools/bpython/stdlib/os.py" && test -f "$1/../share/bloodtools/THIRD_PARTY_LICENSES.md"
  grep -q 'import check passed' "$tmp/log"
}
source_install "$tmp/source/bin"
test ! -e "$tmp/source/share/bloodtools/bpython/stdlib/test"
source_install "$tmp/source-bundle/bin" --single-file
for name in $tools; do
  test -x "$tmp/source/bin/$name"
  test -L "$tmp/source-bundle/bin/$name"
done
echo 'PASS 23 CLIs, bpython library, pinning, source, bundle, uninstall and older releases'

# The site serves a copy.
cmp install.sh docs/install.sh || { echo 'docs/install.sh is not the current install.sh: copy it before the release' >&2; exit 1; }
echo 'PASS the copy in docs/'
