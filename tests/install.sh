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

printf '#!/bin/sh\necho runtime\n' > "$tmp/tools/bpython"
printf '#!/bin/sh\necho hub\n' > "$tmp/tools/bloodtools"
tar -czf "$ASSET" -C "$tmp/tools" bloodtools bpython
BLOODTOOLS_SHA256=$(digest) sh install.sh --prefix "$tmp/archive" --with-bpython
test "$("$tmp/archive/bpython")" = runtime

printf '#!/bin/sh\necho "[PASS] bpython 1 B"\n' > "$ASSET"
BLOODTOOLS_SHA256=invalid sh install.sh --sha256 "$(digest)" --single-file --with-bpython --prefix "$tmp/bundle"
test -L "$tmp/bundle/bpython"
printf '#!/bin/sh\necho "[PASS] btest 1 B"\n' > "$ASSET"
sh install.sh --sha256 "$(digest)" --single-file --with-bpython --prefix "$tmp/missing" 2> "$tmp/log"
test ! -L "$tmp/missing/bpython"
grep -q -- '--from-source --with-bpython' "$tmp/log"
echo 'PASS installer pinning and optional runtime'
