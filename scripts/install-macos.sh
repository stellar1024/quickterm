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

echo "==> 安装到 $INSTALL_DIR ..."
mkdir -p "$INSTALL_DIR"
if [[ -w "$INSTALL_DIR" ]]; then
  rm -rf "$INSTALL_DIR/$APP_NAME.app"
  cp -R "$APP_SRC" "$INSTALL_DIR/"
  # 移除下载隔离属性，避免「已损坏，无法打开」提示（本项目未做 Apple 公证）
  xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP_NAME.app" 2>/dev/null || true
else
  sudo rm -rf "$INSTALL_DIR/$APP_NAME.app"
  sudo cp -R "$APP_SRC" "$INSTALL_DIR/"
  sudo xattr -dr com.apple.quarantine "$INSTALL_DIR/$APP_NAME.app" 2>/dev/null || true
fi

echo "✅ 已安装: $INSTALL_DIR/$APP_NAME.app"
echo "   可在「应用程序」或启动台中找到 $APP_NAME。"
