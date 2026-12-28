#!/bin/sh
# Run after building ./bloodtools in cli/. The file:// release tree is offline.
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export SYNC_TEST_ROOT="$tmp"
export COPYFILE_DISABLE=1
./bloodtools sync --help > "$tmp/help"
grep -q "bloodtools sync --pin FILE" "$tmp/help"
names=$(sh ../install.sh --list-tools)
case "$(uname -sm)" in
  'Darwin arm64') platform=darwin-arm64; key=darwin_arm64 ;;
  'Linux x86_64') platform=linux-x86_64; key=linux_x86_64 ;;
  *) exit 77 ;;
esac
release="$tmp/download/v1.2.3"
asset=bloodtools-v1.2.3-$platform.tar.gz
mkdir -p "$release" "$tmp/src" "$tmp/installed" "$tmp/current" "$tmp/original"
cp ../install.sh "$tmp/install.sh"
for name in $names; do
  printf '#!/bin/sh\necho "%s 1.2.3"\n' "$name" > "$tmp/src/$name"
  chmod +x "$tmp/src/$name"
  printf '#!/bin/sh\necho "%s old"\n' "$name" > "$tmp/original/$name"
  chmod +x "$tmp/original/$name"
  cp "$tmp/original/$name" "$tmp/installed/$name"
  if [ "$name" != bloodtools ]; then ln -s bloodtools "$tmp/current/$name"; fi
done
cp ./bloodtools "$tmp/current/bloodtools"
cp ./bloodtools "$tmp/installed/bloodtools"
cat > "$tmp/src/bloodtools" <<'HUB'
#!/bin/sh
case "$1" in
  --version) echo 'bloodtools 1.2.3' ;;
  doctor) echo "doctor $HOME" >> "$SYNC_TEST_ROOT/events"; test ! -f "$HOME/broken" ;;
  *) exit 2 ;;
esac
HUB
tar -czf "$release/$asset" -C "$tmp/src" $names
digest() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  else sha256sum "$1" | awk '{print $1}'; fi
}
sha=$(digest "$release/$asset")
printf '%s  %s\n' "$sha" "$asset" > "$release/SHA256SUMS"
pin="$tmp/pin.json"
make_pin() {
  printf '{"version":"v1.2.3","%s_tar_sha256":"%s","hosts":["modern","fresh","old"]}\n' "$key" "$1" > "$pin"
}
expect() {
  want=$1
  shift
  code=0
  "$@" > "$tmp/result" 2> "$tmp/log" || code=$?
  if [ "$code" != "$want" ]; then
    cat "$tmp/result" "$tmp/log" >&2
    echo "expected exit $want, got $code" >&2
    exit 1
  fi
}
tag=$("$tmp/current/bloodtools" --version | awk '{print $2}')
printf '{"version":"v%s","%s_bin_sha256":"%s"}\n' "$tag" "$key" "$sha" > "$pin"
expect 0 "$tmp/current/bloodtools" sync --pin "$pin" --check --json --base-url "file://$tmp/missing"
grep -q '"status":"up_to_date"' "$tmp/result"
grep -q '"check_only":true' "$tmp/result"
cat "$tmp/result"
local_sync() {
  ./bloodtools sync --dir "$tmp/installed" --pin "$pin" --base-url "file://$tmp" --json "$@"
}
make_pin "$sha"
expect 1 local_sync --check
grep -q '"status":"out_of_date"' "$tmp/result"
make_pin "$(printf '%064d' 0)"
expect 1 local_sync
grep -q '"status":"error"' "$tmp/result"
cmp ./bloodtools "$tmp/installed/bloodtools"
for name in $names; do
  if [ "$name" != bloodtools ]; then cmp "$tmp/original/$name" "$tmp/installed/$name"; fi
done
test ! -e "$tmp/installed/.bloodtools-update"
make_pin "$sha"
expect 0 local_sync
grep -q '"status":"updated"' "$tmp/result"
for name in $names; do cmp "$tmp/src/$name" "$tmp/installed/$name"; done
expect 0 local_sync --check
grep -q '"status":"up_to_date"' "$tmp/result"
expect 0 local_sync --force
grep -q '"status":"updated"' "$tmp/result"
echo "PASS local check, verified update, SHA refusal, force"

cat > "$tmp/bssh" <<'MOCK'
#!/bin/sh
set -eu
case "$1" in
  exec)
    export HOME="$SYNC_TEST_ROOT/$2"
    export PATH="/usr/bin:/bin"
    test "$3" = --
    case "$6" in
      *' update --version '*) echo "update $2" >> "$SYNC_TEST_ROOT/events" ;;
      *'install.sh'*) echo "bootstrap $2" >> "$SYNC_TEST_ROOT/events" ;;
    esac
    shift 3
    exec "$@" ;;
  pull) cp "${2#*:}" "$3" ;;
  upgrade)
    test "$3" = --bin
    cmp "$4" "$SYNC_TEST_ROOT/src/bssh"
    echo "upgrade $2" >> "$SYNC_TEST_ROOT/events"
    if [ "$2" = old ]; then echo "daemon not running" >&2; exit 1; fi ;;
  *) exit 2 ;;
esac
MOCK
chmod +x "$tmp/bssh"
mkdir -p "$tmp/modern/.local/bin" "$tmp/old/.local/bin" "$tmp/fresh"
cp ./bloodtools "$tmp/modern/.local/bin/bloodtools"
printf '#!/bin/sh\necho bloodtools 0.5.0\n' > "$tmp/old/.local/bin/bloodtools"
chmod +x "$tmp/old/.local/bin/bloodtools"
remote_sync() {
  ./bloodtools sync --remote-only --pin "$pin" --base-url "file://$tmp" --bssh-bin "$tmp/bssh" --json "$@"
}
expect 1 remote_sync --all --check
test ! -e "$tmp/events" && test ! -e "$tmp/fresh/.local"
expect 0 remote_sync --host modern --hosts fresh,old --host modern
grep -q '"all_ok":true' "$tmp/result"
grep -q 'warning: old bssh upgrade' "$tmp/log"
grep -qx 'update modern' "$tmp/events"
grep -qx 'bootstrap fresh' "$tmp/events"
grep -qx 'bootstrap old' "$tmp/events"
for host in modern fresh old; do
  grep -qx "upgrade $host" "$tmp/events"
  grep -Fqx "doctor $tmp/$host" "$tmp/events"
  cmp "$tmp/src/bloodtools" "$tmp/$host/.local/bin/bloodtools"
done
test "$(wc -l < "$tmp/events" | tr -d ' ')" = 9
expect 0 remote_sync --all --check
test "$(wc -l < "$tmp/events" | tr -d ' ')" = 9
mkdir "$tmp/bad"
touch "$tmp/bad/broken"
expect 1 remote_sync --host bad
grep -q '"status":"error"' "$tmp/result"
echo "PASS remote update, fresh and legacy bootstrap, doctor, daemon upgrade and check"

# A bundle carries a standalone daemon. The upgrade must get that member,
# never the host's multicall executable or the controller's local binary.
bundle="bloodtools-v1.2.3-$platform.bin"
{
  printf '#!/bin/sh\ncase "$1" in\n'
  printf '  --version) echo "bloodtools 1.2.3" ;;\n'
  printf '  doctor) exit 0 ;;\n  verify)\n'
  for name in $names; do
    if [ "$name" != bloodtools ]; then printf '    echo "[PASS] %s 1 B"\n' "$name"; fi
  done
  printf '    ;;\n  *) exit 2 ;;\nesac\nexit 0\n'
} > "$tmp/bundle-hub"
chmod +x "$tmp/bundle-hub"
./bloodtools pack --bin-dir "$tmp/src" --self "$tmp/bundle-hub" --out "$release/$bundle" > /dev/null
bin_sha=$(digest "$release/$bundle")
printf '%s  %s\n' "$bin_sha" "$bundle" >> "$release/SHA256SUMS"
printf '{"version":"v1.2.3","%s_bin_sha256":"%s"}\n' "$key" "$bin_sha" > "$pin"
mkdir "$tmp/bundled"
expect 0 remote_sync --host bundled --single-file
grep -qx 'upgrade bundled' "$tmp/events"
test -L "$tmp/bundled/.local/bin/bssh"
expect 0 remote_sync --host bundled --check
grep -q '"status":"up_to_date"' "$tmp/result"
expect 0 local_sync --single-file --force
test -L "$tmp/installed/bssh"
expect 0 local_sync --check
printf '\nexit 1\n' >> "$tmp/install.sh"
expect 1 remote_sync --host tampered --single-file
test ! -e "$tmp/tampered/.local"
grep -q 'installer checksum mismatch' "$tmp/result"
echo "PASS bundle sync, standalone daemon extraction and installer checksum refusal"
