#!/bin/sh
# Stage a native release locally. No upload, tagging or source checkout.
# BIN_DIR holds the 21 binaries. BPYTHON_DIR is a bpython checkout or a folder with its stdlib/.
set -eu
[ "$#" -eq 3 ] || { echo "usage: sh scripts/package.sh BIN_DIR BPYTHON_DIR OUT_DIR" >&2; exit 2; }
root=$(CDPATH="" cd "$(dirname "$0")/.." && pwd)
bin=$(CDPATH="" cd "$1" && pwd)
stdlib=$(CDPATH="" cd "$2/stdlib" && pwd)
mkdir -p "$3"
out=$(CDPATH="" cd "$3" && pwd)
tools=$(sh "$root/install.sh" --list-tools)
version=$(sed -n 's/^DEFAULT_VERSION="v\(.*\)"$/\1/p' "$root/install.sh")
for tool in $tools; do
  [ -s "$bin/$tool" ] && [ -f "$bin/$tool" ] && [ -x "$bin/$tool" ] && [ ! -L "$bin/$tool" ] ||
    { echo "expected standalone executable $tool" >&2; exit 1; }
done
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=darwin-arm64 ;;
  Linux-x86_64) platform=linux-x86_64 ;;
  *) echo "unsupported prebuilt platform" >&2; exit 1 ;;
esac
[ "$("$bin/bloodtools" --version)" = "bloodtools $version" ] || { echo "expected bloodtools $version" >&2; exit 1; }
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT

# The archive has the binaries at its root and the library under share/, with modes that no umask can change.
export COPYFILE_DISABLE=1
share="$stage/tree/share/bloodtools"
mkdir -p "$share/bpython"
for tool in $tools; do cp "$bin/$tool" "$stage/tree/$tool"; chmod 0755 "$stage/tree/$tool"; done
cp "$root/THIRD_PARTY_LICENSES.md" "$share/THIRD_PARTY_LICENSES.md"
if git -C "$2" ls-files --error-unmatch stdlib/os.py >/dev/null 2>&1; then
  # Only files that Git knows, so that no cache or local file gets in.
  git -C "$2" ls-files -z stdlib | grep -zv '^stdlib/test/' > "$stage/files"
  (cd "$2" && tar --null -T "$stage/files" -cf -) | tar -xf - -C "$share/bpython"
else
  cp -R "$stdlib" "$share/bpython/stdlib"
  rm -rf "$share/bpython/stdlib/test"
fi
find "$stage/tree/share" -name __pycache__ -type d -prune -exec rm -rf {} +
find "$stage/tree/share" -type d -exec chmod 0755 {} +
find "$stage/tree/share" -type f -perm -u+x -exec chmod 0755 {} +
find "$stage/tree/share" -type f ! -perm -u+x -exec chmod 0644 {} +

base=bloodtools-v$version-$platform
cd "$out"
tar -czf "$base.tar.gz" -C "$stage/tree" $tools share
"$bin/bloodtools" pack --bin-dir "$stage/tree" --share-dir "$share" --out "$base.bin"
verified=$("./$base.bin" verify)
printf '%s\n' "$verified" | tail -3
for tool in $tools; do
  [ "$tool" = bloodtools ] && continue
  printf '%s\n' "$verified" | awk -v name="$tool" '$1 == "[PASS]" && $2 == name { found=1 } END { exit !found }' ||
    { echo "bundle missing $tool" >&2; exit 1; }
done
"$bin/bloodtools" pack compare "$base.bin" "$base.tar.gz"
# A valid manifest cannot detect a hub that drops the hook event on stdin.
decision=$(printf '%s\n' '{"tool_name":"Bash","tool_input":{"command":"git status"}}' |
  XDG_CACHE_HOME="$stage/cache" "./$base.bin" bguard dispatch --provider claude)
[ "$decision" = '{}' ] || { echo "bundled dispatch did not allow git status" >&2; exit 1; }
if command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$base.tar.gz" "$base.bin" > SHA256SUMS
else
  sha256sum "$base.tar.gz" "$base.bin" > SHA256SUMS
fi
