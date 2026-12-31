#!/bin/sh
# Run after building ./bloodtools (or set BLOODTOOLS_BIN) in cli/, and before every tag. The release trees are file:// folders, so nothing goes online.
# Part one syncs stand-ins of the tools to this computer and to mock hosts. Part two packs the real suite with
# scripts/package.sh, compares both archives, installs them in three ways and starts all 23 commands.
# Part two needs the other 22 commands in one folder on PATH, and bpython with its library.
set -eu
cd "$(dirname "$0")"
hub=${BLOODTOOLS_BIN:-./bloodtools}
all=$(cd "$(mktemp -d)" && pwd -P)
trap 'rm -rf "$all"' EXIT
export COPYFILE_DISABLE=1
# A bundle unpacks what it runs into a cache.
export HOME="$all/home" XDG_CACHE_HOME="$all/cache"
mkdir "$HOME" "$XDG_CACHE_HOME"
names=$(sh ../install.sh --list-tools)
case "$(uname -sm)" in
  'Darwin arm64') platform=darwin-arm64; key=darwin_arm64 ;;
  'Linux x86_64') platform=linux-x86_64; key=linux_x86_64 ;;
  *) exit 77 ;;
esac
digest() {
  if command -v shasum >/dev/null 2>&1; then shasum -a 256 "$1" | awk '{print $1}'
  else sha256sum "$1" | awk '{print $1}'; fi
}
expect() {
  want=$1
  shift
  code=0
  "$@" > "$tmp/result" 2> "$tmp/log" || code=$?
  if [ "$code" != "$want" ]; then
    cat "$tmp/result" "$tmp/log" >&2
    echo "$*: expected exit $want, got $code" >&2
    exit 1
  fi
}
# Every line of these scripts that starts with `test` or `grep` is a check. This one says which failed.
check() { "$@" || { echo "FAIL $*" >&2; exit 1; }; }

# The library of bpython as a release carries it, small.
mock_share() {
  lib="$1/bpython/stdlib"
  mkdir -p "$lib/encodings" "$lib/json"
  for file in os.py site.py encodings/__init__.py json/__init__.py; do echo "# $file" > "$lib/$file"; done
  echo 'Copyright (c) 2026 Jeff Garzik' > "$1/THIRD_PARTY_LICENSES.md"
}

mocks() {
  tmp="$all/mocks"
  mkdir "$tmp"
  export SYNC_TEST_ROOT="$tmp"
  "$hub" sync --help > "$tmp/help"
  check grep -q "bloodtools sync --pin FILE" "$tmp/help"
  release="$tmp/download/v1.2.3"
  asset=bloodtools-v1.2.3-$platform.tar.gz
  bundle=bloodtools-v1.2.3-$platform.bin
  installed="$tmp/local/bin"
  mkdir -p "$release" "$tmp/src" "$installed" "$tmp/current" "$tmp/original"
  cp ../install.sh "$tmp/install.sh"
  for name in $names; do
    printf '#!/bin/sh\necho "%s 1.2.3"\n' "$name" > "$tmp/src/$name"
    chmod +x "$tmp/src/$name"
    printf '#!/bin/sh\necho "%s old"\n' "$name" > "$tmp/original/$name"
    chmod +x "$tmp/original/$name"
    cp "$tmp/original/$name" "$installed/$name"
    if [ "$name" != bloodtools ]; then ln -s bloodtools "$tmp/current/$name"; fi
  done
  cp "$hub" "$tmp/current/bloodtools"
  cp "$hub" "$installed/bloodtools"
  mock_share "$tmp/src/share/bloodtools"
  # Like the real one, this bpython starts anywhere, but imports only with its library in ../share.
  cat > "$tmp/src/bpython" <<'RUNTIME'
#!/bin/sh
case "$*" in *import*) test -f "$(dirname "$0")/../share/bloodtools/bpython/stdlib/json/__init__.py" || exit 1 ;; esac
echo "bpython 1.2.3"
RUNTIME
  # The hub, alone and as the head of a bundle. A bundle also runs under the names of its members.
  {
    printf '#!/bin/sh\nnames="%s"\n' "$(echo "$names" | tr '\n' ' ')"
    cat <<'HUB'
case "$(basename "$0")" in
  bpython) case "$*" in *import*) test -f "$(dirname "$0")/../share/bloodtools/bpython/stdlib/json/__init__.py" ;; esac; exit ;;
esac
case "$1" in
  --version) echo 'bloodtools 1.2.3' ;;
  doctor) echo "doctor $HOME" >> "$SYNC_TEST_ROOT/events"; test ! -f "$HOME/broken" ;;
  verify) for name in $names; do [ "$name" = bloodtools ] || echo "[PASS] $name 1 B"; done ;;
  unpack) [ "$2" = --share-only ] && [ "$3" = --share-dir ] && mkdir -p "$4" && cp -R "$SYNC_TEST_ROOT/src/share/bloodtools/." "$4" ;;
  *) exit 2 ;;
esac
exit
HUB
  } > "$tmp/src/bloodtools"
  # shellcheck disable=SC2086
  tar -czf "$release/$asset" -C "$tmp/src" $names share
  sha=$(digest "$release/$asset")
  printf '%s  %s\n' "$sha" "$asset" > "$release/SHA256SUMS"
  pin="$tmp/pin.json"
  make_pin() {
    printf '{"version":"v1.2.3","%s_tar_sha256":"%s","hosts":["modern","fresh","old"]}\n' "$key" "$1" > "$pin"
  }
  # installed_whole BIN: the library is there and nothing of an older one or of a stage stays.
  installed_whole() {
    lib="$1/../share/bloodtools"
    check diff -r "$tmp/src/share/bloodtools" "$lib"
    check test ! -e "$1/.bloodtools-update"
    check "$1/bpython" -c 'import json' > /dev/null
  }
  tag=$("$tmp/current/bloodtools" --version | awk '{print $2}')
  printf '{"version":"v%s","%s_bin_sha256":"%s"}\n' "$tag" "$key" "$sha" > "$pin"
  # The right version without its library is not up to date.
  expect 1 "$tmp/current/bloodtools" sync --pin "$pin" --check --json --base-url "file://$tmp/missing"
  mock_share "$tmp/share/bloodtools"
  expect 0 "$tmp/current/bloodtools" sync --pin "$pin" --check --json --base-url "file://$tmp/missing"
  check grep -q '"status":"up_to_date"' "$tmp/result"
  check grep -q '"check_only":true' "$tmp/result"
  local_sync() {
    "$hub" sync --dir "$installed" --pin "$pin" --base-url "file://$tmp" --json "$@"
  }
  make_pin "$sha"
  expect 1 local_sync --check
  check grep -q '"status":"out_of_date"' "$tmp/result"
  make_pin "$(printf '%064d' 0)"
  expect 1 local_sync
  check grep -q '"status":"error"' "$tmp/result"
  check cmp "$hub" "$installed/bloodtools"
  for name in $names; do
    if [ "$name" != bloodtools ]; then check cmp "$tmp/original/$name" "$installed/$name"; fi
  done
  check test ! -e "$installed/.bloodtools-update"
  check test ! -e "$tmp/local/share/bloodtools/bpython"
  # An older library goes as a whole.
  mkdir -p "$tmp/local/share/bloodtools/bpython/stdlib"
  touch "$tmp/local/share/bloodtools/bpython/stdlib/os.py" "$tmp/local/share/bloodtools/bpython/stdlib/stale.py"
  make_pin "$sha"
  expect 0 local_sync
  check grep -q '"status":"updated"' "$tmp/result"
  for name in $names; do check cmp "$tmp/src/$name" "$installed/$name"; done
  installed_whole "$installed"
  expect 0 local_sync --check
  check grep -q '"status":"up_to_date"' "$tmp/result"
  expect 0 local_sync --force
  check grep -q '"status":"updated"' "$tmp/result"
  echo "PASS local check, verified update, bpython library, SHA refusal, force"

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
  rm -f "$tmp/events"
  cp "$hub" "$tmp/modern/.local/bin/bloodtools"
  # This one cannot install a release with a library, so the pinned installer has to.
  printf '#!/bin/sh\necho bloodtools 0.6.7\n' > "$tmp/old/.local/bin/bloodtools"
  chmod +x "$tmp/old/.local/bin/bloodtools"
  remote_sync() {
    "$hub" sync --remote-only --pin "$pin" --base-url "file://$tmp" --bssh-bin "$tmp/bssh" --json "$@"
  }
  expect 1 remote_sync --all --check
  check test ! -e "$tmp/events"
  check test ! -e "$tmp/fresh/.local"
  expect 0 remote_sync --host modern --hosts fresh,old,modern
  check grep -q '"all_ok":true' "$tmp/result"
  check grep -q 'warning: old bssh upgrade' "$tmp/log"
  check grep -qx 'update modern' "$tmp/events"
  check grep -qx 'bootstrap fresh' "$tmp/events"
  check grep -qx 'bootstrap old' "$tmp/events"
  for host in modern fresh old; do
    check grep -qx "upgrade $host" "$tmp/events"
    check grep -Fqx "doctor $tmp/$host" "$tmp/events"
    check cmp "$tmp/src/bloodtools" "$tmp/$host/.local/bin/bloodtools"
    installed_whole "$tmp/$host/.local/bin"
  done
  check test "$(wc -l < "$tmp/events" | tr -d ' ')" = 9
  expect 0 remote_sync --all --check
  check test "$(wc -l < "$tmp/events" | tr -d ' ')" = 9
  mkdir "$tmp/bad"
  touch "$tmp/bad/broken"
  expect 1 remote_sync --host bad
  check grep -q '"status":"error"' "$tmp/result"
  echo "PASS remote update, fresh and legacy bootstrap, doctor, daemon upgrade and check"

  # A bundle carries a standalone daemon. The upgrade must get that member,
  # never the host's multicall executable or the controller's local binary.
  "$hub" pack --bin-dir "$tmp/src" --share-dir "$tmp/src/share/bloodtools" --self "$tmp/src/bloodtools" --out "$release/$bundle" > /dev/null
  expect 0 "$hub" pack compare "$release/$bundle" "$release/$asset" --json
  check grep -q '"ok":true.*"executables":23,"payload_files":5,"drift":\[\]' "$tmp/result"
  # drift WORDS: the archive of the changed copy differs from the bundle, and the report says how.
  drift() {
    # shellcheck disable=SC2086
    tar -czf "$tmp/changed.tar.gz" -C "$tmp/changed" $names share
    expect 1 "$hub" pack compare "$release/$bundle" "$tmp/changed.tar.gz"
    check grep -q "DRIFT.*$1" "$tmp/result"
    rm -rf "$tmp/changed"; cp -Rp "$tmp/src" "$tmp/changed"
  }
  cp -Rp "$tmp/src" "$tmp/changed"
  echo x >> "$tmp/changed/share/bloodtools/bpython/stdlib/os.py"; drift stdlib/os.py
  chmod 0755 "$tmp/changed/share/bloodtools/bpython/stdlib/site.py"; drift stdlib/site.py
  touch "$tmp/changed/share/bloodtools/bpython/stdlib/new.py"; drift stdlib/new.py
  echo '# x' >> "$tmp/changed/bgit"; drift bgit
  bin_sha=$(digest "$release/$bundle")
  printf '%s  %s\n' "$bin_sha" "$bundle" >> "$release/SHA256SUMS"
  printf '{"version":"v1.2.3","%s_bin_sha256":"%s"}\n' "$key" "$bin_sha" > "$pin"
  mkdir "$tmp/bundled"
  expect 0 remote_sync --host bundled --single-file
  check grep -qx 'upgrade bundled' "$tmp/events"
  check test -L "$tmp/bundled/.local/bin/bssh"
  installed_whole "$tmp/bundled/.local/bin"
  expect 0 remote_sync --host bundled --check
  check grep -q '"status":"up_to_date"' "$tmp/result"
  expect 0 local_sync --single-file --force
  check test -L "$installed/bssh"
  installed_whole "$installed"
  expect 0 local_sync --check
  printf '\nexit 1\n' >> "$tmp/install.sh"
  expect 1 remote_sync --host tampered --single-file
  check test ! -e "$tmp/tampered/.local"
  check grep -q 'installer checksum mismatch' "$tmp/result"
  echo "PASS pack compare and drift, bundle sync, standalone daemon extraction and installer checksum refusal"
}

suite() {
  tmp="$all/suite"
  mkdir -p "$tmp/stage"
  tools=$(cd "$(dirname "$(command -v bpython)")" && pwd -P)
  for name in $names; do
    if [ "$name" != bloodtools ]; then cp "$tools/$name" "$tmp/stage/$name"; fi
  done
  cp "$hub" "$tmp/stage/bloodtools"
  version=$("$hub" --version | awk '{print $2}')
  release="$tmp/releases/download/v$version"
  sh ../scripts/package.sh "$tmp/stage" "$tools/../share/bloodtools/bpython" "$release"
  base="$release/bloodtools-v$version-$platform"
  expect 0 "$hub" pack compare "$base.bin" "$base.tar.gz" --json
  check grep -q '"ok":true.*"executables":23,' "$tmp/result"

  # The three installs do not touch each other.
  for kind in tar bin; do
    if [ "$kind" = tar ]; then file="$base.tar.gz"; layout=--tarball; else file="$base.bin"; layout=--single-file; fi
    pin_tmp=$(mktemp "$tmp/$kind.pin.XXXXXX")
    printf '{"version":"v%s","%s_%s_sha256":"%s"}\n' "$version" "$key" "$kind" "$(digest "$file")" > "$pin_tmp"
    mv "$pin_tmp" "$tmp/$kind.json"
    mkdir -p "$tmp/$kind/bin"
    "$hub" sync --dir "$tmp/$kind/bin" --pin "$tmp/$kind.json" --base-url "file://$tmp/releases" "$layout" --json > "$tmp/$kind.log" 2>&1 &
    if [ "$kind" = tar ]; then first=$!; else second=$!; fi
  done
  sh ../install.sh --base-url "file://$tmp/releases" --sha256 "$(digest "$base.tar.gz")" --prefix "$tmp/script/bin" > "$tmp/script.log" 2>&1 &
  third=$!
  for pid in "$first" "$second" "$third"; do wait "$pid" || { cat "$tmp"/*.log >&2; echo "an install failed" >&2; exit 1; }; done
  check test -L "$tmp/bin/bin/bgit"
  check test ! -L "$tmp/tar/bin/bgit"
  for kind in tar bin script; do
    bin="$tmp/$kind/bin"
    for name in $names; do
      check test "$("$bin/$name" --version 2>&1)" = "$("$tmp/stage/$name" --version 2>&1)"
    done
    # Compiled modules and plain ones, each from the library that was just installed.
    where=$(cd "$tmp" && "$bin/bpython" -I -c 'import collections, decimal, hashlib, json, os, sqlite3, ssl, zlib; print(os.path.realpath(os.__file__))')
    # A bundle starts bpython from the cache, with the library that lies in the bundle.
    case "$kind $where" in
      "bin $XDG_CACHE_HOME/bloodtools/"*/stdlib/os.py | "tar $tmp/tar/share/bloodtools/bpython/stdlib/os.py" | "script $tmp/script/share/bloodtools/bpython/stdlib/os.py") ;;
      *) echo "FAIL the library of the $kind install is $where" >&2; exit 1 ;;
    esac
    check cmp "$where" "$tmp/$kind/share/bloodtools/bpython/stdlib/os.py"
    expect 0 env PATH="$bin:/usr/bin:/bin" "$bin/bloodtools" doctor --json
    check grep -q '"bpython"' "$tmp/result"
    for command in facts 'doctor --harness'; do
      # shellcheck disable=SC2086
      expect 0 env PATH="$bin:/usr/bin:/bin" "$bin/bloodtools" $command --json --pin "$tmp/tar.json"
      for field in '"healthy_tools":23' '"pin_status":"aligned"' '"stdlib_ok":true' '"cli_contract":true' '"mcp_contract":true'; do
        check grep -q "$field" "$tmp/result"
      done
    done
    echo "PASS $kind install: 23 commands, bpython imports, doctor, harness and facts"
  done
  for kind in tar bin; do
    expect 0 "$tmp/$kind/bin/bloodtools" sync --dir "$tmp/$kind/bin" --pin "$tmp/$kind.json" --check --json --base-url "file://$tmp/none"
    check grep -q '"status":"up_to_date"' "$tmp/result"
  done
  echo "PASS the packed release of v$version"
}

mocks > "$all/mocks.log" 2>&1 &
one=$!
suite > "$all/suite.log" 2>&1 &
two=$!
code=0
wait "$one" || code=1
wait "$two" || code=1
cat "$all/mocks.log" "$all/suite.log"
[ "$code" = 0 ] || { echo "FAIL sync_e2e.sh" >&2; exit 1; }
echo "PASS every check of sync_e2e.sh"
