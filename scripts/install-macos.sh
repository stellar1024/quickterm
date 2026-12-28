#!/usr/bin/env bash
# QuickTerm macOS 脚本安装
# 用法:
#   ./scripts/install-macos.sh              # 安装 GitHub 最新发布版
#   ./scripts/install-macos.sh --local      # 安装本地刚打好的包
#   QUICKTERM_VERSION=1.0.0 ./scripts/install-macos.sh
set -euo pipefail

REPO="stellar1024/quickterm"
APP_NAME="QuickTerm"
INSTALL_DIR="${QUICKTERM_APP_DIR:-/Applications}"
USE_LOCAL=false
if [[ "${1:-}" == "--local" ]]; then
  USE_LOCAL=true
fi

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误: 此脚本仅适用于 macOS。" >&2
  exit 1
fi
if ! command -v curl >/dev/null 2>&1; then
  echo "错误: 需要 curl。" >&2
  exit 1
fi

TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

if $USE_LOCAL; then
  REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
  ZIP_PATH="$(ls -1 "$REPO_ROOT"/dist/macos/*.zip 2>/dev/null | head -n 1 || true)"
  if [[ -z "$ZIP_PATH" ]]; then
    echo "错误: 未找到本地构建产物，请先运行 ./macos/build_macos.sh" >&2
    exit 1
  fi
  echo "==> 使用本地安装包: $ZIP_PATH"
else
  VERSION="${QUICKTERM_VERSION:-}"
  if [[ -z "$VERSION" ]]; then
    echo "==> 查询最新版本 ..."
    LATEST_URL="$(curl -fsSLI -o /dev/null -w '%{url_effective}' "https://github.com/$REPO/releases/latest" || true)"
    TAG="${LATEST_URL##*/}"
    VERSION="${TAG#v}"
  fi
  if [[ -z "$VERSION" || "$VERSION" == "latest" || "$VERSION" == "releases" ]]; then
    echo "错误: 无法获取最新版本，请确认仓库已发布 Release，或使用 QUICKTERM_VERSION 指定版本。" >&2
    exit 1
  fi
  URL="https://github.com/$REPO/releases/download/v${VERSION}/${APP_NAME}-${VERSION}-macOS-universal.zip"
  echo "==> 下载 $URL"
  ZIP_PATH="$TMP_DIR/QuickTerm.zip"
  curl -fL --retry 3 "$URL" -o "$ZIP_PATH"
fi

echo "==> 解压 ..."
ditto -x -k "$ZIP_PATH" "$TMP_DIR/unpack"
APP_SRC="$TMP_DIR/unpack/$APP_NAME.app"
if [[ ! -d "$APP_SRC" ]]; then
  echo "错误: 安装包中未找到 $APP_NAME.app" >&2
  exit 1
fi

# 退出正在运行的旧版本，避免覆盖时占用文件
pkill -x "$APP_NAME" 2>/dev/null || true

# 用 ditto 复制（比 cp -R 更完整地保留权限、时间戳与扩展属性）
install_app() {
  local dir="$1"
  shift
  "$@" mkdir -p "$dir"
  "$@" rm -rf "$dir/$APP_NAME.app"
  "$@" ditto "$APP_SRC" "$dir/$APP_NAME.app"
  # 移除下载隔离属性，避免「已损坏，无法打开」提示（本项目未做 Apple 公证）
  "$@" xattr -dr com.apple.quarantine "$dir/$APP_NAME.app" 2>/dev/null || true
}

if [[ -w "$INSTALL_DIR" ]]; then
  echo "==> 安装到 $INSTALL_DIR ..."
  install_app "$INSTALL_DIR"
elif [[ -t 0 ]]; then
  echo "==> 安装到 $INSTALL_DIR（需要管理员权限）..."
  sudo -v
  install_app "$INSTALL_DIR" sudo
else
  # 非交互环境且没有写权限时，退回用户级「应用程序」目录
  ORIGINAL_DIR="$INSTALL_DIR"
  INSTALL_DIR="$HOME/Applications"
  echo "==> 没有 $ORIGINAL_DIR 的写权限，改为安装到 $INSTALL_DIR ..."
  install_app "$INSTALL_DIR"
fi

APP_PATH="$INSTALL_DIR/$APP_NAME.app"
if [[ ! -d "$APP_PATH" ]]; then
  echo "错误: 安装后未找到 $APP_PATH" >&2
  exit 1
fi

# 注册到 LaunchServices，让 Finder / 启动台立刻识别到这个 App
LSREGISTER="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"
if [[ -x "$LSREGISTER" ]]; then
  "$LSREGISTER" -f "$APP_PATH" >/dev/null 2>&1 || true
fi

# 在 Finder 中显示已安装的 App，方便确认安装位置
open -R "$APP_PATH" >/dev/null 2>&1 || true

echo "✅ 已安装: $APP_PATH"
echo "   下一步: 在刚打开的 Finder 窗口里，把 $APP_NAME 拖到 Finder 顶部工具栏。"
echo "   之后在访达里切换文件夹，点一下工具栏上的 $APP_NAME，就会直接在这里打开终端。"
echo "   首次点击请允许 QuickTerm 控制「访达」（系统设置 → 隐私与安全性 → 自动化）。"
