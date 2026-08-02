#!/bin/bash
# 把 KQ2 繁中化的引擎改動套到一棵乾淨的 ScummVM 原始碼樹(兩軌都套)。
# 用法:tools/apply_patches.sh <scummvm-src-dir>
# 目錄不存在就自己 clone + checkout 到 pinned commit(CI 用)。
set -euo pipefail
SRC="${1:?用法: apply_patches.sh <scummvm-src-dir>}"
HERE="$(cd "$(dirname "$0")/.." && pwd)"
PINNED="$(cat "$HERE/patches/UPSTREAM_COMMIT.txt")"

if [ ! -d "$SRC" ]; then
  echo ">> clone ScummVM → $SRC"
  git clone --quiet https://github.com/scummvm/scummvm.git "$SRC"
fi
echo ">> 目標樹:$SRC"
echo ">> pinned upstream:$PINNED"
git -C "$SRC" checkout --quiet "$PINNED"

# 1) 新增檔(ChtGuiFont:ScummVM 啟動器清單的中文遊戲名字型),patch 裡沒有,整檔複製
cp "$HERE/patches/chtfont.cpp" "$SRC/gui/chtfont.cpp"
cp "$HERE/patches/chtfont.h"   "$SRC/gui/chtfont.h"

# 2) AGI 軌(1985 原版):字型檔存在即啟用(不可用 --language)、forceHires 640x400、
#    systemUI/狀態列中文、OBJECT 道具名走 displayText、F8 中英切換
patch -p1 -d "$SRC" < "$HERE/patches/0001-agi-cht-kq2.patch"

# 3) AGS 軌(AGDI 重製 v2.0)相容修正:viewless 角色 guard、TTF 行距 CompatHeight
#    (config cht_font_realheight)、AssetMgr SearchMan fallback(extrapath 供 .tra/ttf)、
#    config-gated 字串 dump hook(cht_dump_strings)。中文化本體走原生 .tra+TTF,零翻譯 patch。
patch -p1 -d "$SRC" < "$HERE/patches/0002-ags-compat-kq2.patch"

# 4) GUI 軌:啟動器清單的中文遊戲名(ScummVM 內建 GUI 字型沒有 CJK 字符,
#    不接這層就是一排方塊)
patch -p1 -d "$SRC" < "$HERE/patches/0003-gui-cht-kq2.patch"

echo ">> 完成。configure(MT-32 必須編入,不可加 --disable-mt32emu;AGS 需 mad+freetype):"
echo "   ./configure --disable-all-engines --enable-engine=agi,ags --disable-detection-full && make -j\$(nproc)"
