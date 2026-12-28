#!/usr/bin/env bash
# QuickTerm macOS 打包脚本
# 用法: ./macos/build_macos.sh [版本号]
# 产物: dist/macos/QuickTerm-<version>-macOS-universal.dmg / .zip
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
VERSION="${1:-${VERSION:-1.0.1}}"
MIN_MACOS="12.0"
APP_NAME="QuickTerm"
DIST_DIR="$ROOT_DIR/dist/macos"
BUILD_DIR="$ROOT_DIR/build/macos"
APP_DIR="$BUILD_DIR/$APP_NAME.app"
ICONSET_DIR="$BUILD_DIR/AppIcon.iconset"
# 可用 ARCHS="arm64" 只构建单架构
ARCHS="${ARCHS:-arm64 x86_64}"

if [[ "$(uname -s)" != "Darwin" ]]; then
  echo "错误: macOS 打包脚本只能在 macOS 上运行（需要 swiftc / sips / iconutil / hdiutil）。" >&2
  exit 1
fi

echo "==> QuickTerm macOS 打包开始 (version $VERSION, archs: $ARCHS)"
rm -rf "$BUILD_DIR"
mkdir -p "$DIST_DIR" "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$ICONSET_DIR"

# 1. 复制 Info.plist 并写入版本号
cp "$SCRIPT_DIR/Info.plist" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleShortVersionString $VERSION" "$APP_DIR/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $VERSION" "$APP_DIR/Contents/Info.plist"

# 2. 编译 Swift（支持通用二进制）
BINARIES=()
for arch in $ARCHS; do
  echo "--> 编译 $arch ..."
  OUT="$BUILD_DIR/QuickTerm-$arch"
  swiftc -O -swift-version 5 \
    -target "${arch}-apple-macos${MIN_MACOS}" \
    -framework AppKit \
    -o "$OUT" \
    "$SCRIPT_DIR/Sources/main.swift" \
    "$SCRIPT_DIR/Sources/AppDelegate.swift"
  BINARIES+=("$OUT")
done

if [[ ${#BINARIES[@]} -gt 1 ]]; then
  lipo -create "${BINARIES[@]}" -output "$APP_DIR/Contents/MacOS/$APP_NAME"
else
  cp "${BINARIES[0]}" "$APP_DIR/Contents/MacOS/$APP_NAME"
fi
chmod +x "$APP_DIR/Contents/MacOS/$APP_NAME"

# 3. 生成 AppIcon.icns
echo "--> 生成图标 ..."
SRC_ICON="$ROOT_DIR/assets/logo.png"
for size in 16 32 128 256 512; do
  sips -z "$size" "$size" "$SRC_ICON" --out "$ICONSET_DIR/icon_${size}x${size}.png" >/dev/null
  double=$((size * 2))
  sips -z "$double" "$double" "$SRC_ICON" --out "$ICONSET_DIR/icon_${size}x${size}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$APP_DIR/Contents/Resources/AppIcon.icns"

# 4. 写入 PkgInfo 并做 ad-hoc 签名（Apple Silicon 要求至少 ad-hoc 签名）
printf 'APPL????' > "$APP_DIR/Contents/PkgInfo"
echo "--> ad-hoc 签名 ..."
codesign --force --deep --sign - "$APP_DIR" >/dev/null
codesign --verify --deep --strict "$APP_DIR"

# 5. 打包 zip
ZIP_PATH="$DIST_DIR/$APP_NAME-$VERSION-macOS-universal.zip"
echo "--> 生成 zip ..."
ditto -c -k --sequesterRsrc --keepParent "$APP_DIR" "$ZIP_PATH"

# 6. 打包 dmg（带安装引导背景 + 固定图标位置）
DMG_PATH="$DIST_DIR/$APP_NAME-$VERSION-macOS-universal.dmg"
VOL_NAME="$APP_NAME $VERSION"
echo "--> 生成 dmg ..."
STAGE_DIR="$BUILD_DIR/dmg"
mkdir -p "$STAGE_DIR/.background"
cp -R "$APP_DIR" "$STAGE_DIR/"
ln -s /Applications "$STAGE_DIR/Applications"
cp "$ROOT_DIR/assets/dmg-background.png" "$STAGE_DIR/.background/background.png"

RW_DMG="$BUILD_DIR/$APP_NAME-rw.dmg"
rm -f "$DMG_PATH" "$RW_DMG"
hdiutil create -volname "$VOL_NAME" -srcfolder "$STAGE_DIR" -ov -format UDRW -fs HFS+ "$RW_DMG" >/dev/null

# 用 Finder 设置窗口尺寸、背景图与图标位置；无图形会话时跳过，不影响产物
if hdiutil attach "$RW_DMG" -nobrowse -noautoopen -readwrite >/dev/null 2>&1; then
  if osascript <<APPLESCRIPT >/dev/null 2>&1
tell application "Finder"
  tell disk "$VOL_NAME"
    open
    set current view of container window to icon view
    set toolbar visible of container window to false
    set statusbar visible of container window to false
    set the bounds of container window to {200, 200, 860, 620}
    set viewOptions to the icon view options of container window
    set arrangement of viewOptions to not arranged
    set icon size of viewOptions to 96
    set background picture of viewOptions to file ".background:background.png"
    set position of item "$APP_NAME.app" of container window to {150, 200}
    set position of item "Applications" of container window to {510, 200}
    update
    close
  end tell
end tell
APPLESCRIPT
  then
    echo "   已设置 DMG 窗口布局"
  else
    echo "   注意: 无法通过 Finder 设置窗口布局（可能没有图形会话），安装包仍可正常使用"
  fi
  sync
  for _ in 1 2 3; do
    hdiutil detach "/Volumes/$VOL_NAME" -quiet && break
    sleep 2
  done
else
  echo "   注意: 无法挂载可写 dmg 设置布局，直接压缩"
fi

hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -o "$DMG_PATH" -ov >/dev/null
rm -f "$RW_DMG"

echo ""
echo "打包完成，产物位于 $DIST_DIR:"
ls -lh "$ZIP_PATH" "$DMG_PATH"
