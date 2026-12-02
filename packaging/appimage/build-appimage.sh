#!/usr/bin/env bash
#
# Build a single-file AppImage for openEuler-recorder.
#
# The AppImage carries the two front-end scripts, the desktop entry and the
# icon. Nothing is compiled and no library is bundled: ffmpeg and PyQt5 are
# taken from the host, exactly like the RPM does. The result is a few
# kilobytes.
#
# Prerequisites
#   appimagetool  No distribution packages it. Download it once from the
#                 official releases page:
#                     https://github.com/AppImage/appimagetool/releases
#                 and place the file appimagetool-<arch>.AppImage either on
#                 PATH, in tools/ next to this script, or let this script
#                 fetch it:  ./build-appimage.sh --download
#   FUSE          appimagetool is itself an AppImage. Where FUSE is not
#                 available (containers, minimal CI images) this script runs
#                 it with --appimage-extract-and-run, which needs no FUSE.
#
# linuxdeploy is deliberately not used here: there is nothing to bundle, the
# Qt5 / PyQt5 runtime is expected from the host distribution. If a fully
# self-contained Qt is ever required, run
#     linuxdeploy --appdir <AppDir> --plugin qt
# on the prepared AppDir before packaging it with appimagetool.
#
# Usage:
#   ./packaging/appimage/build-appimage.sh [--download] [--output DIR]
#
#   --download      fetch appimagetool into tools/ if it is missing
#   --output DIR    directory for the resulting AppImage (default: dist/)
#
set -euo pipefail

NAME="openEuler-recorder"
VERSION="0.1.0"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/../.." && pwd)"
TOOLS_DIR="$SCRIPT_DIR/tools"
OUT_DIR="$REPO_ROOT/dist"
DO_DOWNLOAD=0

ARCH="$(uname -m)"
case "$ARCH" in
    x86_64|aarch64) ;;
    *) echo "WARNING: architecture '$ARCH' is untested, continuing anyway" >&2 ;;
esac

usage() {
    cat <<'USAGE'
Usage: build-appimage.sh [options]

  --download      download appimagetool into tools/ when it is missing
  --output DIR    write the AppImage to DIR (default: <repo>/dist)
  -h, --help      show this help
USAGE
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --download) DO_DOWNLOAD=1; shift ;;
        --output)
            if [ "$#" -lt 2 ]; then
                echo "ERROR: --output needs a directory argument" >&2
                exit 2
            fi
            OUT_DIR="$2"
            shift 2
            ;;
        -h|--help) usage; exit 0 ;;
        *)
            echo "ERROR: unknown option: $1" >&2
            usage >&2
            exit 2
            ;;
    esac
done

find_appimagetool() {
    if [ -n "${APPIMAGETOOL:-}" ] && [ -x "${APPIMAGETOOL}" ]; then
        printf '%s\n' "$APPIMAGETOOL"
        return 0
    fi
    if command -v appimagetool >/dev/null 2>&1; then
        command -v appimagetool
        return 0
    fi
    local candidate
    for candidate in \
        "$TOOLS_DIR/appimagetool-$ARCH.AppImage" \
        "$SCRIPT_DIR/appimagetool-$ARCH.AppImage"
    do
        if [ -x "$candidate" ]; then
            printf '%s\n' "$candidate"
            return 0
        fi
    done
    return 1
}

download_appimagetool() {
    local url="https://github.com/AppImage/appimagetool/releases/download/continuous/appimagetool-$ARCH.AppImage"
    local dest="$TOOLS_DIR/appimagetool-$ARCH.AppImage"

    mkdir -p "$TOOLS_DIR"
    echo "==> Downloading appimagetool from $url"
    if command -v curl >/dev/null 2>&1; then
        curl -fL --retry 3 --output "$dest" "$url"
    elif command -v wget >/dev/null 2>&1; then
        wget -O "$dest" "$url"
    else
        echo "ERROR: neither curl nor wget is available; download the file by hand:" >&2
        echo "       $url" >&2
        exit 1
    fi
    chmod +x "$dest"
}

if ! APPIMAGETOOL="$(find_appimagetool)"; then
    if [ "$DO_DOWNLOAD" -eq 1 ]; then
        download_appimagetool
        APPIMAGETOOL="$TOOLS_DIR/appimagetool-$ARCH.AppImage"
    else
        cat >&2 <<MISSING
ERROR: appimagetool was not found, an AppImage cannot be produced without it.

appimagetool is not shipped by any distribution. Download it once:

    https://github.com/AppImage/appimagetool/releases

then either put it on PATH:

    install -Dm755 appimagetool-$ARCH.AppImage ~/.local/bin/appimagetool

or drop it next to this script:

    $SCRIPT_DIR/appimagetool-$ARCH.AppImage

or let this script download it:

    $0 --download

MISSING
        exit 1
    fi
fi

if [ ! -x "$APPIMAGETOOL" ]; then
    echo "ERROR: appimagetool is not executable: $APPIMAGETOOL" >&2
    exit 1
fi

for required in \
    openEuler-recorder \
    openEuler-recorder-gui \
    share/applications/openEuler-recorder-gui.desktop \
    share/icons/hicolor/scalable/apps/openEuler-recorder.svg
do
    if [ ! -f "$REPO_ROOT/$required" ]; then
        echo "ERROR: required source file is missing: $REPO_ROOT/$required" >&2
        exit 1
    fi
done

echo "==> openEuler-recorder $VERSION ($ARCH)"
echo "    source tree : $REPO_ROOT"
echo "    appimagetool: $APPIMAGETOOL"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

APPDIR="$WORK_DIR/AppDir"
mkdir -p "$APPDIR/usr/bin" \
         "$APPDIR/usr/share/applications" \
         "$APPDIR/usr/share/icons/hicolor/scalable/apps"

echo "==> Preparing the AppDir"
install -Dm755 "$REPO_ROOT/openEuler-recorder" "$APPDIR/usr/bin/openEuler-recorder"
install -Dm755 "$REPO_ROOT/openEuler-recorder-gui" "$APPDIR/usr/bin/openEuler-recorder-gui"
install -Dm644 "$REPO_ROOT/share/icons/hicolor/scalable/apps/openEuler-recorder.svg" \
    "$APPDIR/usr/share/icons/hicolor/scalable/apps/openEuler-recorder.svg"

# The icon must also sit at the AppDir root, where appimagetool picks it up by
# the Icon= name of the desktop entry.
install -Dm644 "$REPO_ROOT/share/icons/hicolor/scalable/apps/openEuler-recorder.svg" \
    "$APPDIR/openEuler-recorder.svg"

# The desktop entry must name the program without an absolute path so that the
# AppRun wrapper resolves it through PATH, and its Icon= must match the icon
# file bundled at the AppDir root.
sed -e 's|^Exec=.*|Exec=openEuler-recorder-gui|' \
    -e 's|^Icon=.*|Icon=openEuler-recorder|' \
    "$REPO_ROOT/share/applications/openEuler-recorder-gui.desktop" \
    > "$APPDIR/openEuler-recorder-gui.desktop"
chmod 644 "$APPDIR/openEuler-recorder-gui.desktop"
install -Dm644 "$APPDIR/openEuler-recorder-gui.desktop" \
    "$APPDIR/usr/share/applications/openEuler-recorder-gui.desktop"

cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/sh
# AppImage entry point: expose the bundled scripts on PATH and start the GUI.
HERE="$(dirname "$(readlink -f "$0")")"
export APPDIR="$HERE"
export PATH="$HERE/usr/bin:$PATH"
exec "$HERE/usr/bin/openEuler-recorder-gui" "$@"
APPRUN
chmod 755 "$APPDIR/AppRun"

mkdir -p "$OUT_DIR"
OUTPUT="$OUT_DIR/$NAME-$VERSION-$ARCH.AppImage"
rm -f "$OUTPUT"

run_appimagetool() {
    case "$APPIMAGETOOL" in
        *.AppImage) "$APPIMAGETOOL" --appimage-extract-and-run "$@" ;;
        *)          "$APPIMAGETOOL" "$@" ;;
    esac
}

echo "==> Running appimagetool"
export ARCH
export VERSION
run_appimagetool "$APPDIR" "$OUTPUT"

if [ ! -s "$OUTPUT" ]; then
    echo "ERROR: appimagetool did not produce $OUTPUT" >&2
    exit 1
fi

chmod +x "$OUTPUT"
echo
echo "==> Build finished:"
echo "    $OUTPUT"
echo
echo "Run it with:  $OUTPUT"
