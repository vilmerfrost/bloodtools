#!/usr/bin/env bash
set -euo pipefail

PREFIX="${PREFIX:-$HOME/.local/bin}"
SRC_DIR="${SRC_DIR:-$HOME/.local/share/bloodtools}"
ALL_TOOLS=(btest bcomp bbrain bdiff-live bmerge bsynth broute bssh bview)

if [ "$#" -gt 0 ]; then
  TOOLS=("$@")
else
  TOOLS=("${ALL_TOOLS[@]}")
fi

command -v blood >/dev/null 2>&1 || { echo "error: blood toolchain not found on PATH (see https://blood-lang.org)" >&2; exit 1; }
command -v git >/dev/null 2>&1 || { echo "error: git not found on PATH" >&2; exit 1; }

mkdir -p "$PREFIX" "$SRC_DIR"

for tool in "${TOOLS[@]}"; do
  repo_dir="$SRC_DIR/$tool"
  if [ -d "$repo_dir/.git" ]; then
    echo "==> Updating $tool"
    git -C "$repo_dir" pull --ff-only
  else
    echo "==> Cloning vilmerfrost/$tool"
    git clone --depth 1 "https://github.com/vilmerfrost/$tool.git" "$repo_dir"
  fi
  echo "==> Building $tool (release)"
  (cd "$repo_dir" && blood build --release -o "$PREFIX/$tool")
  echo "    installed $PREFIX/$tool"
done

echo ""
echo "Done. Installed ${#TOOLS[@]} tool(s) into $PREFIX."
