#!/usr/bin/env bash
#
# Build the openEuler-recorder RPM from this source tree.
#
# The script packages the sources into the tarball rpmbuild expects, copies it
# and the spec into a private rpmbuild topdir, then runs rpmbuild.
#
# Usage:
#   ./packaging/build-rpm.sh                 # binary + source RPM (rpmbuild -ba)
#   ./packaging/build-rpm.sh --srpm          # source RPM only (rpmbuild -bs)
#   ./packaging/build-rpm.sh --worktree      # package the working tree with tar
#                                            # instead of "git archive HEAD"
#   ./packaging/build-rpm.sh --topdir DIR    # use DIR as the rpmbuild topdir
#
# Environment:
#   RPMBUILD_TOP   default rpmbuild topdir, overridden by --topdir
#
# Requirements: rpm-build (rpmbuild), tar, gzip, and git when the tarball is
# taken from a commit.
#
set -euo pipefail

NAME="openEuler-recorder"
VERSION="0.1.0"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
SPEC_FILE="$SCRIPT_DIR/$NAME.spec"

MODE="ba"
FROM_WORKTREE=0
TOP_DIR="${RPMBUILD_TOP:-$HOME/rpmbuild}"

# rpmbuild takes the source file name from the last component of Source0, which
# is "%{url}/archive/v%{version}.tar.gz" -> v<version>.tar.gz. Keep in sync.
TARBALL_NAME="v$VERSION.tar.gz"

usage() {
    cat <<'USAGE'
Usage: build-rpm.sh [options]

  --srpm          build the source RPM only (rpmbuild -bs)
  --worktree      package the current working tree instead of git HEAD
  --topdir DIR    use DIR as the rpmbuild topdir (default: $HOME/rpmbuild)
  -h, --help      show this help
USAGE
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --srpm)     MODE="bs"; shift ;;
        --worktree) FROM_WORKTREE=1; shift ;;
        --topdir)
            if [ "$#" -lt 2 ]; then
                echo "ERROR: --topdir needs a directory argument" >&2
                exit 2
            fi
            TOP_DIR="$2"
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

if ! command -v rpmbuild >/dev/null 2>&1; then
    cat >&2 <<'MISSING'
ERROR: rpmbuild was not found, the RPM cannot be built.

Install the RPM build tooling first:

    openEuler / Fedora / RHEL:   sudo dnf install rpm-build rpmdevtools
    Debian / Ubuntu:             sudo apt install rpm

MISSING
    exit 1
fi

if [ ! -f "$SPEC_FILE" ]; then
    echo "ERROR: spec file is missing: $SPEC_FILE" >&2
    exit 1
fi

for required in \
    openEuler-recorder \
    openEuler-recorder-gui \
    share/applications/openEuler-recorder-gui.desktop \
    share/icons/hicolor/scalable/apps/openEuler-recorder.svg \
    README.md \
    LICENSE
do
    if [ ! -f "$REPO_ROOT/$required" ]; then
        echo "ERROR: required source file is missing: $REPO_ROOT/$required" >&2
        exit 1
    fi
done

echo "==> openEuler-recorder $VERSION"
echo "    source tree : $REPO_ROOT"
echo "    rpmbuild top: $TOP_DIR"
echo "    mode        : rpmbuild -$MODE"

mkdir -p "$TOP_DIR/SOURCES" "$TOP_DIR/SPECS" "$TOP_DIR/BUILD" \
         "$TOP_DIR/BUILDROOT" "$TOP_DIR/RPMS" "$TOP_DIR/SRPMS"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
TARBALL="$WORK_DIR/$TARBALL_NAME"

if [ "$FROM_WORKTREE" -eq 0 ] \
   && command -v git >/dev/null 2>&1 \
   && git -C "$REPO_ROOT" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    echo "==> Creating the source tarball from git HEAD"
    if [ -n "$(git -C "$REPO_ROOT" status --porcelain 2>/dev/null || true)" ]; then
        echo "    WARNING: the working tree has uncommitted changes." >&2
        echo "             They are not included; rerun with --worktree to package them." >&2
    fi
    git -C "$REPO_ROOT" archive \
        --format=tar.gz \
        --prefix="$NAME-$VERSION/" \
        --output="$TARBALL" \
        HEAD
else
    echo "==> Creating the source tarball from the working tree (tar)"
    tar --create --gzip --file "$TARBALL" \
        --transform "s,^\.,$NAME-$VERSION," \
        --exclude="./.git" \
        --exclude="./.git/*" \
        --exclude="./dist" \
        --exclude="./dist/*" \
        --exclude="*.rpm" \
        --exclude="*.tar.gz" \
        --exclude="*.AppImage" \
        --exclude="__pycache__" \
        --exclude="*.pyc" \
        -C "$REPO_ROOT" .
fi

if [ ! -s "$TARBALL" ]; then
    echo "ERROR: the source tarball was not created: $TARBALL" >&2
    exit 1
fi

install -m 644 "$TARBALL" "$TOP_DIR/SOURCES/$TARBALL_NAME"
install -m 644 "$SPEC_FILE" "$TOP_DIR/SPECS/$NAME.spec"

echo "==> Running rpmbuild -$MODE"
rpmbuild "-$MODE" "$TOP_DIR/SPECS/$NAME.spec" \
    --define "_topdir $TOP_DIR" \
    --define "_sourcedir $TOP_DIR/SOURCES" \
    --define "_specdir $TOP_DIR/SPECS" \
    --define "_builddir $TOP_DIR/BUILD" \
    --define "_buildrootdir $TOP_DIR/BUILDROOT" \
    --define "_rpmdir $TOP_DIR/RPMS" \
    --define "_srcrpmdir $TOP_DIR/SRPMS"

echo
echo "==> Build finished, produced packages:"
FOUND=0
while IFS= read -r pkg; do
    FOUND=1
    echo "    $pkg"
done < <(find "$TOP_DIR/RPMS" "$TOP_DIR/SRPMS" -type f -name "$NAME-$VERSION-*.rpm" 2>/dev/null | sort)

if [ "$FOUND" -eq 0 ]; then
    echo "ERROR: rpmbuild reported success but no RPM was found under $TOP_DIR" >&2
    exit 1
fi

echo
echo "Install with:  sudo dnf install <path-to-rpm>"
