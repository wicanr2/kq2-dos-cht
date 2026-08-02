#!/usr/bin/env bash
# 把 patched ScummVM(AGI+AGS 雙軌)打包成 Linux x86_64 AppImage。
# 沿用 KQ1 做法:包內 AppRun 每次啟動在 $HOME 下產生/更新 scummvm.ini
# (kq2agi + kq2agdi 兩個 target),開 ScummVM Launcher 讓玩家清單選版。
#
# 用法: tools/package_appimage.sh <patch|full>
#   patch — 引擎 + 中文資料(dist-cht),不含遊戲、不附 MT-32 ROM → GitHub Release
#   full  — 引擎 + 中文資料 + 整個 game/(AGI+AGS 含語音/音樂包;MT-32 ROM 如本機有)
#           → 只進本機 dist-all/
#
# KQ2 注意:AGS 軌的 chinese.tra/agsfnt*.ttf 由引擎的 SearchMan fallback 從
# extrapath 取得(patch 0002),玩家遊戲夾不需放任何檔案。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO_ROOT="$(cd "$ROOT/.." && pwd)"
source "$ROOT/tools/pkg_common.sh"

MODE="${1:-}"
case "$MODE" in
  patch|full) ;;
  *) echo "用法: $0 <patch|full>" >&2; exit 1 ;;
esac

BUILD_IMG="kq2-build:latest"
STAGE="$ROOT/build/appimg-$MODE"
APPDIR="$STAGE/AppDir"

if [ "$MODE" = "full" ]; then
  DIST="$REPO_ROOT/dist-all"
  OUT="$DIST/KQ2-CHT-full-x86_64.AppImage"
else
  DIST="$REPO_ROOT/dist"
  OUT="$DIST/KQ2-CHT-patch-x86_64.AppImage"
fi

mkdir -p "$DIST"
rm -rf "$APPDIR"; mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/lib" "$APPDIR/usr/share/cht"

echo ">> [$MODE] 複製 scummvm + strip"
cp "$ROOT/scummvm-src/scummvm" "$APPDIR/usr/bin/scummvm"
docker run --rm --name kq2-pkg-strip -v "$APPDIR/usr/bin:/b" "$BUILD_IMG" strip /b/scummvm 2>/dev/null || true

echo ">> [$MODE] 收集共享庫(kq2-build 內 ldd,排除 glibc 核心)"
docker run --rm --name kq2-pkg-libs \
  -v "$APPDIR/usr/bin/scummvm:/collect/bin:ro" \
  -v "$APPDIR/usr/lib:/collect/out" \
  -v "$ROOT/tools/pkg_collect_libs.py:/collect/collect.py:ro" \
  -w /collect "$BUILD_IMG" python3 collect.py bin out
echo "   $(ls "$APPDIR/usr/lib" | wc -l) 個 .so"

echo ">> [$MODE] 放入中文資料(兩軌:translation.tsv/kq2_*.fnt + chinese.tra/agsfnt*.ttf)"
cp -r "$ROOT/dist-cht/." "$APPDIR/usr/share/cht/"

# GUI theme:少了它啟動器退回內建樣式,中文遊戲名變方塊(KQ1 同)
cp "$ROOT/scummvm-src/gui/themes/scummremastered.zip" "$APPDIR/usr/share/cht/"

if [ "$MODE" = "full" ]; then
  stage_mt32_rom "$APPDIR/usr/share/cht" || true
  echo ">> [full] 放入整個 game/(AGI 1985 + AGS 重製含語音/音樂包)"
  mkdir -p "$APPDIR/usr/share/game"
  cp -r "$ROOT/game/." "$APPDIR/usr/share/game/"
fi

rm -f "$APPDIR/AppRun"
cat > "$APPDIR/AppRun" <<'APPRUN'
#!/bin/bash
set -e
HERE="$(dirname "$(readlink -f "$0")")"
export LD_LIBRARY_PATH="$HERE/usr/lib:${LD_LIBRARY_PATH:-}"
BIN="$HERE/usr/bin/scummvm"
EXTRA="$HERE/usr/share/cht"
GAMEROOT="$HERE/usr/share/game"

CFG="$HOME/.config/kq2-cht/__VARIANT__-scummvm.ini"
mkdir -p "$(dirname "$CFG")"

AGI_PATH=""
AGS_PATH=""
if [ -f "$GAMEROOT/KQ2/OBJECT" ]; then
  AGI_PATH="$GAMEROOT/KQ2"
elif [ -f "$CFG" ]; then
  AGI_PATH=$(awk '/^\[kq2agi\]/{f=1;next}/^\[/{f=0}f&&/^path=/{sub(/^path=/,"");print;exit}' "$CFG")
fi
if [ -f "$GAMEROOT/KQ2VGA/KQ2VGA.exe" ]; then
  AGS_PATH="$GAMEROOT/KQ2VGA"
elif [ -f "$CFG" ]; then
  AGS_PATH=$(awk '/^\[kq2agdi\]/{f=1;next}/^\[/{f=0}f&&/^path=/{sub(/^path=/,"");print;exit}' "$CFG")
fi

MT32LINE=""
[ -f "$EXTRA/MT32_CONTROL.ROM" ] && MT32LINE="music_driver=mt32"

cat > "$CFG" <<EOF
[scummvm]
# 啟動器清單的中文遊戲名要 GUI 字型(kq2_gui.fnt),game section 的 extrapath 那時未生效
extrapath=$EXTRA
themepath=$EXTRA

[kq2agi]
description=國王密令 II（1985 AGI 原版）
engineid=agi
gameid=kq2
extrapath=$EXTRA
$( [ -n "$AGI_PATH" ] && echo "path=$AGI_PATH" )
$MT32LINE

[kq2agdi]
description=國王密令 II（2002 AGS 重製版,英語語音中文字幕）
engineid=ags
gameid=kq2agdi
extrapath=$EXTRA
translation=chinese
cht_font_realheight=true
$( [ -n "$AGS_PATH" ] && echo "path=$AGS_PATH" )
EOF

exec "$BIN" --config="$CFG" "$@"
APPRUN
sed -i "s/__VARIANT__/$MODE/" "$APPDIR/AppRun"
chmod +x "$APPDIR/AppRun"

cat > "$APPDIR/kq2-cht.desktop" <<DESK
[Desktop Entry]
Type=Application
Name=國王密令 II（King's Quest II，繁體中文版）
Comment=King's Quest II 繁體中文化 — ScummVM patch（AGI 1985 + AGS 2002 重製雙版）
Exec=AppRun
Icon=kq2-cht
Categories=Game;
Terminal=false
DESK
cp "$ROOT/tools/assets/kq2-cht.png" "$APPDIR/kq2-cht.png"
ln -sf kq2-cht.png "$APPDIR/.DirIcon"

rm -f "$OUT"
echo ">> [$MODE] appimagetool 打包(--appimage-extract-and-run 免 FUSE)"
docker run --rm --name kq2-pkg-appimagetool -v "$STAGE:/stage" -v "$ROOT/tools/.cache:/cache:ro" -e ARCH=x86_64 -w /stage \
  "$BUILD_IMG" bash -c "apt-get update -qq >/dev/null && apt-get install -y -qq file >/dev/null && \
    /cache/appimagetool-x86_64.AppImage --appimage-extract-and-run 'AppDir' '/stage/$(basename "$OUT")' && \
    chown $(id -u):$(id -g) '/stage/$(basename "$OUT")'"
mv "$STAGE/$(basename "$OUT")" "$OUT"
chmod +x "$OUT"
echo ">> [$MODE] 完成: $OUT ($(du -h "$OUT" | cut -f1))"
