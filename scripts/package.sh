#!/bin/sh
# Stage a native release locally. No upload, tagging or source checkout.
set -eu
[ "$#" -eq 2 ] || { echo "usage: sh scripts/package.sh BIN_DIR OUT_DIR" >&2; exit 2; }
root=$(CDPATH="" cd "$(dirname "$0")/.." && pwd)
bin=$(CDPATH="" cd "$1" && pwd)
mkdir -p "$2"
out=$(CDPATH="" cd "$2" && pwd)
tools=$(sh "$root/install.sh" --list-tools)
for tool in $tools; do
  [ -s "$bin/$tool" ] && [ -f "$bin/$tool" ] && [ -x "$bin/$tool" ] && [ ! -L "$bin/$tool" ] ||
    { echo "expected standalone executable $tool" >&2; exit 1; }
done
case "$(uname -s)-$(uname -m)" in
  Darwin-arm64) platform=darwin-arm64 ;;
  Linux-x86_64) platform=linux-x86_64 ;;
  *) echo "unsupported prebuilt platform" >&2; exit 1 ;;
esac
[ "$("$bin/bloodtools" --version)" = "bloodtools 0.5.4" ] || { echo "expected bloodtools 0.5.4" >&2; exit 1; }
base=bloodtools-v0.5.4-$platform
cd "$out"
COPYFILE_DISABLE=1 tar -czf "$base.tar.gz" -C "$bin" $tools
"$bin/bloodtools" pack --bin-dir "$bin" --out "$base.bin"
verified=$("./$base.bin" verify)
printf '%s\n' "$verified"
for tool in $tools; do
  [ "$tool" = bloodtools ] && continue
  printf '%s\n' "$verified" | awk -v name="$tool" '$1 == "[PASS]" && $2 == name { found=1 } END { exit !found }' ||
    { echo "bundle missing $tool" >&2; exit 1; }
done
# A valid manifest cannot detect a hub that drops the hook event on stdin.
cache=$(mktemp -d)
trap 'rm -rf "$cache"' EXIT
decision=$(printf '%s\n' '{"tool_name":"Bash","tool_input":{"command":"git status"}}' |
  XDG_CACHE_HOME="$cache" "./$base.bin" bguard dispatch --provider claude)
[ "$decision" = '{}' ] || { echo "bundled dispatch did not allow git status" >&2; exit 1; }
if command -v shasum >/dev/null 2>&1; then
  shasum -a 256 "$base.tar.gz" "$base.bin" > SHA256SUMS
else
  sha256sum "$base.tar.gz" "$base.bin" > SHA256SUMS
fi
