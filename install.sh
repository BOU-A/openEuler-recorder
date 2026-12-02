#!/bin/bash
# openEuler Recorder installer
#
# Usage:
#   ./install.sh              install for the current user (~/.local)
#   ./install.sh --system     install system-wide (/usr/local, needs root)
#   ./install.sh --prefix DIR install under DIR
#   ./install.sh --uninstall  remove an existing installation
#
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLI_NAME="openEuler-recorder"
GUI_NAME="openEuler-recorder-gui"
ICON_NAME="openEuler-recorder"

usage() {
    cat <<'EOF'
openEuler Recorder 安装脚本

用法:
  ./install.sh                安装到当前用户目录 (~/.local)
  ./install.sh --system       安装到系统目录 (/usr/local，需要 root)
  ./install.sh --prefix DIR   安装到指定前缀
  ./install.sh --uninstall    卸载
  ./install.sh --help         显示本帮助
EOF
}

SYSTEM=0
PREFIX=""
UNINSTALL=0

while [ $# -gt 0 ]; do
    case "$1" in
        --system)     SYSTEM=1 ;;
        --prefix)     shift; PREFIX="${1:?--prefix 需要一个目录参数}" ;;
        --prefix=*)   PREFIX="${1#--prefix=}" ;;
        --uninstall)  UNINSTALL=1 ;;
        -h|--help)    usage; exit 0 ;;
        *)            echo "未知参数: $1" >&2; usage >&2; exit 1 ;;
    esac
    shift
done

if [ "$SYSTEM" -eq 1 ]; then
    [ "$(id -u)" -eq 0 ] || { echo "错误: --system 需要 root 权限" >&2; exit 1; }
    PREFIX="${PREFIX:-/usr/local}"
fi

if [ -n "$PREFIX" ]; then
    BIN_DIR="$PREFIX/bin"
    SHARE_DIR="$PREFIX/share"
else
    BIN_DIR="$HOME/.local/bin"
    SHARE_DIR="$HOME/.local/share"
fi

DESKTOP_DIR="$SHARE_DIR/applications"
ICON_DIR="$SHARE_DIR/icons/hicolor/scalable/apps"
DOC_DIR="$SHARE_DIR/doc/openEuler-recorder"

if [ "$UNINSTALL" -eq 1 ]; then
    echo "正在卸载..."
    rm -f "$BIN_DIR/$CLI_NAME" "$BIN_DIR/$GUI_NAME"
    rm -f "$DESKTOP_DIR/$GUI_NAME.desktop"
    rm -f "$ICON_DIR/$ICON_NAME.svg"
    rm -rf "$DOC_DIR"
    if command -v update-desktop-database >/dev/null 2>&1; then
        update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
    fi
    echo "已卸载。录制文件保留在 ~/Videos/Recordings"
    exit 0
fi

# --- 依赖检查（缺失只警告，不中断）---
warn=0
if ! command -v ffmpeg >/dev/null 2>&1; then
    echo "警告: 未找到 ffmpeg，录制功能无法使用。" >&2
    echo "      openEuler/Fedora: sudo dnf install ffmpeg" >&2
    warn=1
fi
if ! python3 -c "import PyQt5" >/dev/null 2>&1; then
    echo "警告: 未找到 PyQt5，图形界面无法使用（命令行版不受影响）。" >&2
    echo "      openEuler/Fedora: sudo dnf install python3-qt5" >&2
    warn=1
fi

# --- 先在临时目录准备好桌面文件，成功后再落盘，避免半装状态 ---
WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT

SRC_DESKTOP="$REPO_DIR/share/applications/$GUI_NAME.desktop"
[ -f "$SRC_DESKTOP" ] || { echo "错误: 缺少 $SRC_DESKTOP" >&2; exit 1; }

# 把 BIN_DIR 转义成安全的 sed 替换串（处理 & | \ 三种字符）
ESCAPED_BIN="$(printf '%s' "$BIN_DIR/$GUI_NAME" | sed 's/[\\&|]/\\&/g')"
sed "s|^Exec=.*|Exec=\"$ESCAPED_BIN\"|" "$SRC_DESKTOP" > "$WORK_DIR/desktop"

if ! grep -q '^Exec="' "$WORK_DIR/desktop"; then
    echo "错误: 无法改写桌面文件的 Exec 行，安装中止" >&2
    exit 1
fi

mkdir -p "$BIN_DIR" "$DESKTOP_DIR" "$ICON_DIR" "$DOC_DIR"

install -m 644 "$WORK_DIR/desktop" "$DESKTOP_DIR/$GUI_NAME.desktop"
install -m 755 "$REPO_DIR/$CLI_NAME" "$BIN_DIR/$CLI_NAME"
install -m 755 "$REPO_DIR/$GUI_NAME" "$BIN_DIR/$GUI_NAME"

SRC_ICON="$REPO_DIR/share/icons/hicolor/scalable/apps/$ICON_NAME.svg"
if [ -f "$SRC_ICON" ]; then
    install -m 644 "$SRC_ICON" "$ICON_DIR/$ICON_NAME.svg"
fi
if [ -f "$REPO_DIR/README.md" ]; then
    install -m 644 "$REPO_DIR/README.md" "$DOC_DIR/README.md"
fi
if [ -f "$REPO_DIR/LICENSE" ]; then
    install -m 644 "$REPO_DIR/LICENSE" "$DOC_DIR/LICENSE"
fi

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$DESKTOP_DIR" >/dev/null 2>&1 || true
fi

echo "安装完成！"
echo "  命令行:   $CLI_NAME"
echo "  图形界面: $GUI_NAME"
echo "  安装位置: $BIN_DIR"
echo
case ":$PATH:" in
    *":$BIN_DIR:"*) ;;
    *) echo "提示: $BIN_DIR 不在 PATH 中，请加入 shell 配置："
       echo "  export PATH=\"$BIN_DIR:\$PATH\"" ;;
esac
if [ "$warn" -eq 1 ]; then
    echo
    echo "注意: 上面有依赖缺失警告，请先安装对应软件包。"
fi
exit 0
