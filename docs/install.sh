#!/usr/bin/env sh
set -eu

REPO="vilmerfrost/bloodtools"
DEFAULT_VERSION="v0.1.0"
ALL_TOOLS="btest bview bbrain bsynth bcomp bdiff-live bmerge broute bssh"

PREFIX="${PREFIX:-$HOME/.local/bin}"
SRC_DIR="${SRC_DIR:-$HOME/.local/share/bloodtools}"
VERSION="${BLOODTOOLS_VERSION:-$DEFAULT_VERSION}"
SINGLE_FILE=0
FROM_SOURCE=0
SELECTED_TOOLS=""

usage() {
  cat <<'EOF'
bloodtools installer — pure-Blood 0.0.25 suite (9 native tools + bloodtools CLI)

Usage:
  curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh
  curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- [OPTIONS] [TOOL...]

Options:
  --single-file       Install the 1-file BLDTLS01 bundle + symlinks for all 9 tools
  --prefix DIR        Install directory (default: ~/.local/bin, or $PREFIX)
  --version TAG       Release tag to install (default: v0.1.0)
  --tool NAME         Install only a specific tool (may be repeated)
  --from-source       Build from source using the local Blood 0.0.25+ toolchain
  -h, --help          Show this help message

Tools:
  btest bview bbrain bsynth bcomp bdiff-live bmerge broute bssh
EOF
}

say() {
  printf '%s\n' "$*"
}

die() {
  printf 'bloodtools install error: %s\n' "$*" >&2
  exit 1
}

is_known_tool() {
  for _t in $ALL_TOOLS; do
    if [ "$_t" = "$1" ]; then
      return 0
    fi
  done
  return 1
}

append_tool() {
  if ! is_known_tool "$1"; then
    die "unknown tool '$1' (valid: $ALL_TOOLS)"
  fi
  if [ -z "$SELECTED_TOOLS" ]; then
    SELECTED_TOOLS="$1"
  else
    SELECTED_TOOLS="$SELECTED_TOOLS $1"
  fi
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --single-file)
      SINGLE_FILE=1
      shift
      ;;
    --from-source)
      FROM_SOURCE=1
      shift
      ;;
    --prefix)
      [ "$#" -ge 2 ] || die "--prefix requires a directory argument"
      PREFIX="$2"
      shift 2
      ;;
    --prefix=*)
      PREFIX="${1#--prefix=}"
      shift
      ;;
    --version)
      [ "$#" -ge 2 ] || die "--version requires a tag argument"
      VERSION="$2"
      shift 2
      ;;
    --version=*)
      VERSION="${1#--version=}"
      shift
      ;;
    --tool)
      [ "$#" -ge 2 ] || die "--tool requires a tool name"
      append_tool "$2"
      shift 2
      ;;
    --tool=*)
      append_tool "${1#--tool=}"
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    -*)
      die "unknown option '$1' (run with --help)"
      ;;
    *)
      append_tool "$1"
      shift
      ;;
  esac
done

case "$VERSION" in
  v*) ;;
  *) VERSION="v$VERSION" ;;
esac

if [ -n "$SELECTED_TOOLS" ]; then
  TOOLS="$SELECTED_TOOLS"
else
  TOOLS="$ALL_TOOLS"
fi

detect_platform() {
  _os="$(uname -s 2>/dev/null || echo unknown)"
  _arch="$(uname -m 2>/dev/null || echo unknown)"
  case "$_os" in
    Darwin) OS_NAME="darwin" ;;
    Linux)  OS_NAME="linux" ;;
    *)      OS_NAME="unknown" ;;
  esac
  case "$_arch" in
    arm64|aarch64) ARCH_NAME="arm64" ;;
    x86_64|amd64)  ARCH_NAME="x86_64" ;;
    *)             ARCH_NAME="unknown" ;;
  esac
  PLATFORM="${OS_NAME}-${ARCH_NAME}"
}

has_prebuilt() {
  case "$PLATFORM" in
    darwin-arm64|linux-x86_64) return 0 ;;
    *) return 1 ;;
  esac
}

download_file() {
  _url="$1"
  _dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL "$_url" -o "$_dest"
  elif command -v wget >/dev/null 2>&1; then
    wget -qO "$_dest" "$_url"
  else
    die "neither curl nor wget is installed"
  fi
}

sha256_file() {
  _file="$1"
  if command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$_file" | awk '{print $1}'
  elif command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$_file" | awk '{print $1}'
  else
    die "neither shasum nor sha256sum is available for SHA-256 verification"
  fi
}

verify_checksum() {
  _file="$1"
  _asset="$2"
  _sums="$3"
  _expected="$(awk -v name="$_asset" '$2 == name { print $1; exit }' "$_sums")"
  [ -n "$_expected" ] || die "asset '$_asset' not found in SHA256SUMS"
  _actual="$(sha256_file "$_file")"
  if [ "$_actual" != "$_expected" ]; then
    die "SHA-256 mismatch for $_asset (expected $_expected, got $_actual)"
  fi
  say "  [OK] SHA-256 verified (${_asset})"
}

install_from_source() {
  command -v blood >/dev/null 2>&1 || die "blood toolchain not found on PATH (see https://blood-lang.org)"
  command -v git >/dev/null 2>&1 || die "git not found on PATH"

  mkdir -p "$PREFIX" "$SRC_DIR"

  _hub_dir="$SRC_DIR/bloodtools"
  if [ -d "$_hub_dir/.git" ]; then
    say "==> Updating bloodtools CLI"
    git -C "$_hub_dir" pull --ff-only
  else
    say "==> Cloning $REPO"
    git clone --depth 1 "https://github.com/$REPO.git" "$_hub_dir"
  fi
  if [ -f "$_hub_dir/cli/package.blood" ]; then
    say "==> Building bloodtools CLI (release)"
    (cd "$_hub_dir/cli" && blood build --release -o "$PREFIX/bloodtools")
    chmod 0755 "$PREFIX/bloodtools"
  fi

  _count=0
  for _tool in $TOOLS; do
    _repo_dir="$SRC_DIR/$_tool"
    if [ -d "$_repo_dir/.git" ]; then
      say "==> Updating $_tool"
      git -C "$_repo_dir" pull --ff-only
    else
      say "==> Cloning vilmerfrost/$_tool"
      git clone --depth 1 "https://github.com/vilmerfrost/$_tool.git" "$_repo_dir"
    fi
    say "==> Building $_tool (release)"
    (
      cd "$_repo_dir"
      if [ -f "package.lock" ]; then
        blood pkg fetch
      fi
      blood build --release -o "$PREFIX/$_tool"
    )
    chmod 0755 "$PREFIX/$_tool"
    say "    installed $PREFIX/$_tool"
    _count=$((_count + 1))
  done

  if [ "$SINGLE_FILE" -eq 1 ] && [ -x "$PREFIX/bloodtools" ]; then
    say "==> Packing single-file bundle at $PREFIX/bloodtools"
    "$PREFIX/bloodtools" pack --bin-dir "$PREFIX" --out "$PREFIX/bloodtools"
    for _tool in $TOOLS; do
      rm -f "$PREFIX/$_tool"
      ln -sf bloodtools "$PREFIX/$_tool"
    done
  fi
  INSTALLED_COUNT="$_count"
}

install_prebuilt() {
  _base_url="https://github.com/$REPO/releases/download/$VERSION"
  _tmp="$(mktemp -d "${TMPDIR:-/tmp}/bloodtools-install.XXXXXX")"
  trap 'rm -rf "$_tmp"' EXIT INT TERM

  mkdir -p "$PREFIX"
  say "==> Downloading SHA256SUMS ($VERSION)"
  download_file "$_base_url/SHA256SUMS" "$_tmp/SHA256SUMS"

  if [ "$SINGLE_FILE" -eq 1 ]; then
    _asset="bloodtools-${VERSION}-${PLATFORM}.bin"
    say "==> Downloading single-file bundle: $_asset"
    download_file "$_base_url/$_asset" "$_tmp/$_asset"
    verify_checksum "$_tmp/$_asset" "$_asset" "$_tmp/SHA256SUMS"

    cp "$_tmp/$_asset" "$PREFIX/bloodtools.tmp.$$"
    chmod 0755 "$PREFIX/bloodtools.tmp.$$"
    mv -f "$PREFIX/bloodtools.tmp.$$" "$PREFIX/bloodtools"

    _count=0
    for _tool in $TOOLS; do
      ln -sf bloodtools "$PREFIX/$_tool"
      _count=$((_count + 1))
    done
    INSTALLED_COUNT="$_count"
    say "  [OK] Installed single-file $PREFIX/bloodtools + $_count symlink(s)"
  else
    _asset="bloodtools-${VERSION}-${PLATFORM}.tar.gz"
    say "==> Downloading release archive: $_asset"
    download_file "$_base_url/$_asset" "$_tmp/$_asset"
    verify_checksum "$_tmp/$_asset" "$_asset" "$_tmp/SHA256SUMS"

    mkdir -p "$_tmp/extract"
    tar -xzf "$_tmp/$_asset" -C "$_tmp/extract"

    if [ -f "$_tmp/extract/bloodtools" ]; then
      cp "$_tmp/extract/bloodtools" "$PREFIX/bloodtools.tmp.$$"
      chmod 0755 "$PREFIX/bloodtools.tmp.$$"
      mv -f "$PREFIX/bloodtools.tmp.$$" "$PREFIX/bloodtools"
    fi

    _count=0
    for _tool in $TOOLS; do
      if [ -f "$_tmp/extract/$_tool" ]; then
        cp "$_tmp/extract/$_tool" "$PREFIX/$_tool.tmp.$$"
        chmod 0755 "$PREFIX/$_tool.tmp.$$"
        mv -f "$PREFIX/$_tool.tmp.$$" "$PREFIX/$_tool"
        _count=$((_count + 1))
      fi
    done
    INSTALLED_COUNT="$_count"
    say "  [OK] Installed bloodtools + $_count tool binary(ies) into $PREFIX"
  fi
}

check_path_hint() {
  case ":${PATH:-}:" in
    *":${PREFIX}:"*) ;;
    *)
      say ""
      say "Note: $PREFIX is not currently on your PATH. Add it to your shell profile:"
      say "  export PATH=\"$PREFIX:\$PATH\""
      ;;
  esac
}

detect_platform
say "bloodtools installer ($VERSION · $PLATFORM · prefix: $PREFIX)"

INSTALLED_COUNT=0
if [ "$FROM_SOURCE" -eq 1 ]; then
  install_from_source
elif has_prebuilt; then
  install_prebuilt
else
  say "No prebuilt archive for $PLATFORM; falling back to --from-source..."
  install_from_source
fi

say ""
if [ "$SINGLE_FILE" -eq 1 ]; then
  say "Done! Installed bloodtools ($VERSION single-file bundle) + $INSTALLED_COUNT tool symlink(s) in $PREFIX."
else
  say "Done! Installed bloodtools ($VERSION) + $INSTALLED_COUNT tool(s) in $PREFIX."
fi
say "Verify your setup with: bloodtools doctor"
check_path_hint
