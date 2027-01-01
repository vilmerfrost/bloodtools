#!/usr/bin/env sh
set -eu

REPO="vilmerfrost/bloodtools"
DEFAULT_VERSION="v0.7.2"
ALL_TOOLS="btest bview bbrain bsynth bcomp bdiff-live bmerge broute bssh bgit bcode bsap blint bguard bcloud bproxy bsandbox bedit bjq bpython bprep bprove"

PREFIX="${PREFIX:-$HOME/.local/bin}"
SRC_DIR="${SRC_DIR:-$HOME/.local/share/bloodtools/src}"
VERSION="${BLOODTOOLS_VERSION:-$DEFAULT_VERSION}"
RELEASE_ROOT=""
UNINSTALL=0
SINGLE_FILE=0
FROM_SOURCE=0
WITH_BPYTHON=0
PIN="${BLOODTOOLS_SHA256-}"
PIN_SET="${BLOODTOOLS_SHA256+x}"
SELECTED_TOOLS=""

usage() {
  cat <<'EOF'
bloodtools installer — pure-Blood 0.0.30 suite (23 CLIs including bloodtools)

Usage:
  curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh
  curl -fsSL https://bloodtools.bloodpkgs.org/install.sh | sh -s -- [OPTIONS] [TOOL...]

Options:
  --single-file       Install the 1-file BLDTLS02 bundle + symlinks for 22 tools
  --uninstall         Remove unchanged suite files and links recorded in the prefix
  --list-tools        Print the 23 release CLI names
  --prefix DIR        Install directory (default: ~/.local/bin, or $PREFIX)
  --version TAG       Release tag to install (default: v0.7.2)
  --base-url URL      HTTPS release mirror or file:/// fixture (requires a pin)
  --sha256 HEX        Pin the archive or single-file bundle (64 hex digits, or $BLOODTOOLS_SHA256)
  --with-bpython      Accepted for older commands: bpython is part of the suite since v0.6.8
  --tool NAME         Install only a specific tool (may be repeated)
  --from-source       Build from source using the local Blood 0.0.30+ toolchain
  -h, --help          Show this help message

Tools (the bloodtools hub is always installed):
  btest bview bbrain bsynth bcomp bdiff-live bmerge broute bssh bgit bcode bsap blint bguard bcloud bproxy bsandbox bedit bjq bpython bprep bprove
Shared libraries: bsafe, bcow and btelemetry (source dependencies, no commands).

bpython is a Python 3.12 runtime by Jeff Garzik (https://github.com/jgarzik/bpython, MIT license).
Its standard library goes to share/bloodtools/bpython/stdlib beside the install directory.
All notices are in share/bloodtools/THIRD_PARTY_LICENSES.md.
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
    --list-tools)
      say "bloodtools $ALL_TOOLS"
      exit 0
      ;;
    --uninstall)
      UNINSTALL=1
      shift
      ;;
    --single-file)
      SINGLE_FILE=1
      shift
      ;;
    --with-bpython)
      WITH_BPYTHON=1
      shift
      ;;
    --base-url)
      [ "$#" -ge 2 ] || die "--base-url requires a releases root"
      case "$2" in
        *'?'*|*'#'*) die "invalid releases root" ;;
        https://?*|file:///?*) RELEASE_ROOT="${2%/}" ;;
        *) die "expected https:// or file:/// releases root" ;;
      esac
      shift 2
      ;;
    --sha256)
      [ "$#" -ge 2 ] || die "--sha256 requires 64 hex digits"
      PIN="$2"
      PIN_SET=x
      shift 2
      ;;
    --sha256=*)
      PIN="${1#--sha256=}"
      PIN_SET=x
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

if [ "$PIN_SET" = x ]; then
  case "$PIN" in
    *[!0123456789abcdefABCDEF]*) die "--sha256 or BLOODTOOLS_SHA256 must contain exactly 64 hex digits" ;;
  esac
  [ "${#PIN}" -eq 64 ] || die "--sha256 or BLOODTOOLS_SHA256 must contain exactly 64 hex digits"
  PIN="$(printf '%s' "$PIN" | tr 'ABCDEF' 'abcdef')"
  [ "$FROM_SOURCE" -eq 0 ] || die "--sha256 only verifies prebuilt releases, remove --from-source"
fi

if [ -n "$RELEASE_ROOT" ] && [ -z "$PIN" ]; then
  die "--base-url requires --sha256 or BLOODTOOLS_SHA256"
fi

case "$PREFIX" in
  /*) ;;
  *) PREFIX="$PWD/$PREFIX" ;;
esac
# The hub, bpython and this script look for shared files here.
SHARE_DIR="$(dirname "$PREFIX")/share/bloodtools"

case "$VERSION" in
  v*) ;;
  *) VERSION="v$VERSION" ;;
esac

if [ -n "$SELECTED_TOOLS" ]; then
  TOOLS="$SELECTED_TOOLS"
else
  TOOLS="$ALL_TOOLS"
  case "$VERSION:$FROM_SOURCE" in
    v0.6.[89]:0) TOOLS="${ALL_TOOLS%% bprep *}" ;;
    v0.6.[1-7]:0)
      TOOLS="${ALL_TOOLS%% bpython *}"
      [ "$WITH_BPYTHON" -eq 0 ] || printf 'Note: %s has no bpython with its library. Install v0.6.8 or later.\n' "$VERSION" >&2 ;;
    v0.6.0:0) TOOLS="${ALL_TOOLS%% bedit *}" ;;
    v0.5.*:0) TOOLS="${ALL_TOOLS%% bproxy *}" ;;
    v0.[0-4].*:0) TOOLS="${ALL_TOOLS%% bgit *}" ;;
  esac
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
  case "$_url" in
    file:///*) cp "${_url#file://}" "$_dest"; return ;;
  esac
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

# One digest for a folder: every name and content, apart from caches that Python writes.
tree_digest() {
  if command -v shasum >/dev/null 2>&1; then _hash="shasum -a 256"; else _hash=sha256sum; fi
  # shellcheck disable=SC2086
  (cd "$1" && find . -type f ! -path '*/__pycache__/*' | LC_ALL=C sort | xargs $_hash) | $_hash | awk '{print $1}'
}

# Keep receipts in the prefix. Never use a path supplied by a receipt.
receipt="$PREFIX/.bloodtools-install"
STDLIB="$SHARE_DIR/bpython/stdlib"
NOTICES="$SHARE_DIR/THIRD_PARTY_LICENSES.md"
record_install() {
  _new=$(mktemp "$PREFIX/.bloodtools-install.XXXXXX")
  for _name in bloodtools $ALL_TOOLS; do
    case " $TOOLS bloodtools " in
      *" $_name "*)
        if [ -L "$PREFIX/$_name" ]; then
          printf '%s link\n' "$_name"
        else
          printf '%s %s\n' "$_name" "$(sha256_file "$PREFIX/$_name")"
        fi ;;
      *)
        if [ -f "$receipt" ]; then
          awk -v name="$_name" '$1 == name {print $1, $2; exit}' "$receipt"
        fi ;;
    esac
  done > "$_new"
  case " $TOOLS " in
    *" bpython "*) printf 'share/stdlib %s\nshare/notices %s\n' "$(tree_digest "$STDLIB")" "$(sha256_file "$NOTICES")" >> "$_new" ;;
    *) [ ! -f "$receipt" ] || awk '$1 ~ /^share\// {print $1, $2}' "$receipt" >> "$_new" ;;
  esac
  mv -f "$_new" "$receipt"
}

if [ "$UNINSTALL" -eq 1 ]; then
  [ -z "$SELECTED_TOOLS" ] || die "--uninstall removes the recorded suite, omit --tool"
  [ -f "$receipt" ] && [ ! -L "$receipt" ] || die "no install receipt in $PREFIX"
  for _name in $ALL_TOOLS bloodtools; do
    _path="$PREFIX/$_name"
    _sig=$(awk -v name="$_name" '$1 == name {print $2; exit}' "$receipt")
    [ -n "$_sig" ] || continue
    if [ -L "$_path" ]; then
      [ "$_sig" = link ] && [ "$(readlink "$_path")" = bloodtools ] || continue
    else
      [ -f "$_path" ] && [ "$(sha256_file "$_path")" = "$_sig" ] || continue
    fi
    rm -f "$_path"
    say "Removed $_path"
  done
  _sig=$(awk '$1 == "share/stdlib" {print $2; exit}' "$receipt")
  if [ -n "$_sig" ] && [ -d "$STDLIB" ] && [ ! -L "$STDLIB" ] && [ "$(tree_digest "$STDLIB")" = "$_sig" ]; then
    rm -rf "$STDLIB"
    say "Removed $STDLIB"
  fi
  _sig=$(awk '$1 == "share/notices" {print $2; exit}' "$receipt")
  if [ -n "$_sig" ] && [ -f "$NOTICES" ] && [ ! -L "$NOTICES" ] && [ "$(sha256_file "$NOTICES")" = "$_sig" ]; then
    rm -f "$NOTICES"
    say "Removed $NOTICES"
  fi
  # Only empty folders go: shims and sources can live here too.
  rmdir "$SHARE_DIR/bpython" "$SHARE_DIR" 2>/dev/null || true
  rm -f "$receipt"
  exit 0
fi

verify_checksum() {
  _file="$1"
  _asset="$2"
  _sums="$3"
  _expected="$PIN"
  if [ -z "$_expected" ]; then
    _expected="$(awk -v name="$_asset" '$2 == name { print $1; exit }' "$_sums")"
    [ -n "$_expected" ] || die "asset '$_asset' not found in SHA256SUMS"
  fi
  _actual="$(sha256_file "$_file")"
  _actual="$(printf '%s' "$_actual" | tr 'ABCDEF' 'abcdef')"
  if [ "$_actual" != "$_expected" ]; then
    die "SHA-256 mismatch for $_asset (expected $_expected, got $_actual)"
  fi
  say "  [OK] SHA-256 verified (${_asset})"
}

check_bpython_headers() {
  if [ "$OS_NAME" = darwin ]; then
    if [ ! -r /opt/homebrew/include/openssl/ssl.h ] || [ ! -r /opt/homebrew/include/lzma.h ]; then
      say "Note: bpython needs OpenSSL and xz headers on macOS. Run 'brew install openssl xz' if missing." >&2
    fi
  fi
}

# Only replace something that is recognizably a Python standard library.
check_stdlib_target() {
  if [ -e "$STDLIB" ] || [ -L "$STDLIB" ]; then
    [ ! -L "$STDLIB" ] && [ -f "$STDLIB/os.py" ] && [ -d "$STDLIB/json" ] ||
      die "$STDLIB exists and is not a Python standard library. Move it or choose another --prefix"
  fi
}

# bpython finds its standard library in ../share/bloodtools beside the folder of the real executable.
install_bpython_stdlib() {
  _src="$1"
  _notices="$2"
  [ -f "$_src/os.py" ] || die "bpython standard library not found at $_src"
  [ -f "$_notices" ] || die "license notices not found at $_notices"
  check_stdlib_target
  mkdir -p "$SHARE_DIR/bpython"
  rm -rf "$STDLIB.tmp.$$"
  cp -R "$_src" "$STDLIB.tmp.$$"
  # The tests of CPython are no part of a release.
  rm -rf "$STDLIB.tmp.$$/test"
  if [ -e "$STDLIB" ]; then
    mv "$STDLIB" "$STDLIB.old.$$"
  fi
  mv "$STDLIB.tmp.$$" "$STDLIB"
  rm -rf "$STDLIB.old.$$"
  cp "$_notices" "$NOTICES.tmp.$$"
  chmod 0644 "$NOTICES.tmp.$$"
  mv -f "$NOTICES.tmp.$$" "$NOTICES"
}

# `bpython --version` works without a standard library, so prove that an import does.
verify_bpython() {
  "$PREFIX/bpython" -I -c 'import json' >/dev/null 2>&1 ||
    die "$PREFIX/bpython cannot run 'import json'. Its standard library belongs in $STDLIB"
  say "  [OK] bpython import check passed"
  if [ -f "$PREFIX/stdlib/os.py" ]; then
    say "Note: $PREFIX/stdlib is from an older bpython and no longer used. You can delete it."
  fi
}

build_tool() (
  _tool="$1"
  _repo_dir="$2/$_tool"
  if [ "$_tool" = bprep ] || [ "$_tool" = bprove ]; then
    _repo_dir="$_hub_dir/$_tool"
    [ -f "$_repo_dir/package.blood" ] || die "missing $_tool package in bloodtools"
  elif [ -d "$_repo_dir/.git" ]; then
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
    blood build --release -o "$PREFIX/$_tool.tmp.$$"
  )
  if [ "$_tool" = bpython ]; then
    install_bpython_stdlib "$_repo_dir/stdlib" "$_hub_dir/THIRD_PARTY_LICENSES.md"
  fi
  chmod 0755 "$PREFIX/$_tool.tmp.$$"
  mv -f "$PREFIX/$_tool.tmp.$$" "$PREFIX/$_tool"
  say "    installed $PREFIX/$_tool"
)

install_from_source() {
  case " $TOOLS " in *" bpython "*) check_bpython_headers; check_stdlib_target ;; esac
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
  [ -f "$_hub_dir/cli/package.blood" ] || die "missing bloodtools CLI package"
  if [ "$SINGLE_FILE" -eq 1 ]; then
    # Pack only this selection, even when the prefix already contains other tools.
    _dest_prefix="$PREFIX"
    _dest_share="$SHARE_DIR"
    _stage=$(mktemp -d "$PREFIX/.bloodtools-build.XXXXXX")
    trap 'rm -rf "$_stage"' EXIT INT TERM
    PREFIX="$_stage/bin"
    use_share "$_stage/share/bloodtools"
    mkdir -p "$PREFIX"
  fi
  say "==> Building bloodtools CLI (release)"
  (cd "$_hub_dir/cli" && blood build --release -o "$PREFIX/bloodtools")
  chmod 0755 "$PREFIX/bloodtools"

  _count=0
  for _tool in $TOOLS; do
    build_tool "$_tool" "$SRC_DIR"
    _count=$((_count + 1))
  done

  if [ "$SINGLE_FILE" -eq 1 ] && [ -x "$PREFIX/bloodtools" ]; then
    say "==> Packing single-file bundle at $_dest_prefix/bloodtools"
    "$PREFIX/bloodtools" pack --bin-dir "$PREFIX" --share-dir "$SHARE_DIR" --out "$_stage/bundle"
    PREFIX="$_dest_prefix"
    use_share "$_dest_share"
    unpack_share "$_stage/bundle"
    mv -f "$_stage/bundle" "$PREFIX/bloodtools"
    for _tool in $TOOLS; do
      rm -f "$PREFIX/$_tool"
      ln -sf bloodtools "$PREFIX/$_tool"
    done
  fi
  INSTALLED_COUNT="$_count"
}

use_share() {
  SHARE_DIR="$1"
  STDLIB="$SHARE_DIR/bpython/stdlib"
  NOTICES="$SHARE_DIR/THIRD_PARTY_LICENSES.md"
}

# The library of bpython and the notices, from a bundle that has proved its digests.
unpack_share() {
  case " $TOOLS " in
    *" bpython "*)
      check_stdlib_target
      "$1" unpack --share-only --share-dir "$SHARE_DIR" >/dev/null || die "cannot unpack the bpython library into $SHARE_DIR" ;;
  esac
}

install_prebuilt() {
  _base_url="${RELEASE_ROOT:-https://github.com/$REPO/releases}/download/$VERSION"
  _tmp="$(mktemp -d "${TMPDIR:-/tmp}/bloodtools-install.XXXXXX")"
  trap 'rm -rf "$_tmp"' EXIT INT TERM

  if [ -z "$PIN" ]; then
    say "==> Downloading SHA256SUMS ($VERSION)"
    download_file "$_base_url/SHA256SUMS" "$_tmp/SHA256SUMS"
  fi

  if [ "$SINGLE_FILE" -eq 1 ]; then
    _asset="bloodtools-${VERSION}-${PLATFORM}.bin"
    say "==> Downloading single-file bundle: $_asset"
    download_file "$_base_url/$_asset" "$_tmp/$_asset"
    verify_checksum "$_tmp/$_asset" "$_asset" "$_tmp/SHA256SUMS"

    chmod 0755 "$_tmp/$_asset"
    "$_tmp/$_asset" verify > "$_tmp/verified" || die "bundle verification failed"
    for _tool in $TOOLS; do
      awk -v name="$_tool" '$1 == "[PASS]" && $2 == name { found=1 } END { exit !found }' "$_tmp/verified" ||
        die "bundle missing $_tool"
    done
    mkdir -p "$PREFIX"
    unpack_share "$_tmp/$_asset"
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
    for _tool in bloodtools $TOOLS; do
      [ -f "$_tmp/extract/$_tool" ] && [ ! -L "$_tmp/extract/$_tool" ] || die "archive missing $_tool"
    done

    mkdir -p "$PREFIX"
    # The library first: a new bpython must never run beside an old one or none.
    case " $TOOLS " in
      *" bpython "*) install_bpython_stdlib "$_tmp/extract/share/bloodtools/bpython/stdlib" "$_tmp/extract/share/bloodtools/THIRD_PARTY_LICENSES.md" ;;
    esac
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
  [ -z "$PIN" ] || die "cannot verify --sha256 without a prebuilt archive for $PLATFORM"
  say "No prebuilt archive for $PLATFORM; falling back to --from-source..."
  install_from_source
fi

case " $TOOLS " in
  *" bpython "*) verify_bpython ;;
esac

record_install
say ""
if [ "$SINGLE_FILE" -eq 1 ]; then
  say "Done! Installed bloodtools ($VERSION single-file bundle) + $INSTALLED_COUNT tool symlink(s) in $PREFIX."
else
  say "Done! Installed bloodtools ($VERSION) + $INSTALLED_COUNT tool(s) in $PREFIX."
fi
say "Verify your setup with: bloodtools doctor"
check_path_hint
