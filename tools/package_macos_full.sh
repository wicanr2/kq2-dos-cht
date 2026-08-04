#!/usr/bin/env bash
# 把 macOS CI 產出的 patch 版 .app(引擎 + 中文資料)在本機注入整個 game/ 與 MT-32 ROM,
# 組成「開箱即玩」的 full 包 → 只進本機 dist-all/,絕不上 GitHub。
#
# 用法: tools/package_macos_full.sh <KQ2-CHT-patch-macos-universal.tar.gz 或 .app 路徑>
#
# 為什麼要一支獨立腳本:macOS 的 .app/.dmg 只能在 macOS host build,但 CI runner 拿不到
# 遊戲資源與 ROM(都 gitignore),所以 CI 只出 patch 版,full 版一律「下載 CI artifact →
# 本機注入」。
#
# KQ2 有 AGI(1985)/ AGS(2002 重製)兩個可玩版本,跟 AppImage 的 AppRun 同一套做法:
# 啟動器 .command 寫一份預先定義 kq2agi / kq2agdi 兩個 target 的 scummvm.ini,
# 再開 ScummVM Launcher 讓玩家挑。
#
# [HARD] 產出只留 dist-all/。ROM 與遊戲資源有版權,不入版控、不上 Release。
# [HARD] 不動 .app bundle(KQ1 GitHub issue #1 教訓:改 CFBundleExecutable 的
#        wrapper 路線會讓玩家「雙擊沒反應」且無錯誤訊息)——啟動邏輯放旁邊的 .command。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO_ROOT="$(cd "$ROOT/.." && pwd)"
source "$ROOT/tools/pkg_common.sh"                 # stage_mt32_rom

SRC="${1:?用法: package_macos_full.sh <patch tar.gz|.app 路徑>}"
DIST="$REPO_ROOT/dist-all"
OUT="$DIST/KQ2-CHT-full-macos-universal.tar.gz"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

echo ">> 展開來源"
if [ -d "$SRC" ] && [[ "$SRC" == *.app ]]; then
  cp -R "$SRC" "$WORK/ScummVM.app"
else
  tar xzf "$SRC" -C "$WORK"
fi
APP="$(find "$WORK" -maxdepth 2 -iname '*.app' -type d | head -1)"
[ -n "$APP" ] || { echo "!! 在 $SRC 裡找不到 .app" >&2; exit 1; }

CHT_DIR="$APP/Contents/Resources/cht-data"
[ -f "$CHT_DIR/translation.tsv" ] || { echo "!! 來源 .app 缺中文資料($CHT_DIR)" >&2; exit 1; }
[ -f "$CHT_DIR/chinese.tra" ]     || { echo "!! 來源 .app 缺 AGS 軌 chinese.tra" >&2; exit 1; }

echo ">> 注入整個 game/(AGI 1985 + AGS 重製含語音/音樂包)"
GAME_DST="$APP/Contents/Resources/game"
rm -rf "$GAME_DST"; mkdir -p "$GAME_DST"
cp -R "$ROOT/game/." "$GAME_DST/"
[ -f "$GAME_DST/KQ2/OBJECT" ]          || echo "!! 警告:AGI 版遊戲檔看起來不完整" >&2
[ -f "$GAME_DST/KQ2VGA/KQ2VGA.exe" ]   || echo "!! 警告:AGS 版遊戲檔看起來不完整" >&2
[ -f "$GAME_DST/KQ2VGA/speech.vox" ]   || echo "!! 警告:語音包不在(仍可玩,無語音)" >&2
[ -f "$GAME_DST/KQ2VGA/1.vf1" ]        || echo "!! 警告:片頭影片不在" >&2

echo ">> MT-32 ROM(完整包專用,AGI 軌)"
stage_mt32_rom "$CHT_DIR" || true

echo ">> 移除舊簽章(內容已改,舊 _CodeSignature 一定失效)"
rm -rf "$APP/Contents/_CodeSignature"

WRAP="$WORK/out"; mkdir -p "$WRAP"
mv "$APP" "$WRAP/ScummVM.app"
cat > "$WRAP/PLAY-KQ2-CHT.command" <<'LAUNCH'
#!/bin/bash
# 啟動器:寫一份設定檔到自己旁邊,再用它啟動未經改動的 ScummVM.app。
# 刻意不寫 ~/Library/Preferences 的全域設定,不覆蓋玩家原本的 ScummVM 設定。
cd "$(dirname "$0")" || exit 1
HERE="$(pwd)"
APP="$HERE/ScummVM.app"
BIN="$APP/Contents/MacOS/scummvm"
EXTRA="$APP/Contents/Resources/cht-data"
GAMEROOT="$APP/Contents/Resources/game"
CFG="$HERE/scummvm.ini"

if [ ! -x "$BIN" ]; then
  echo "找不到 $BIN"
  echo "請確認整個資料夾都解開了,而且 ScummVM.app 與這支啟動器放在一起。"
  read -n1 -p "按任意鍵關閉…"
  exit 1
fi

MT32LINE=""
[ -f "$EXTRA/MT32_CONTROL.ROM" ] && MT32LINE="music_driver=mt32"

# 每次啟動都重寫設定檔。舊版只在檔案不存在時寫,玩家把資料夾搬過位置之後,留下來的
# 絕對路徑就永遠是錯的,ScummVM 開起來是空清單也沒有錯誤訊息(GitHub issue #1)。
cat > "$CFG" <<EOF
[scummvm]
gui_language=en
extrapath=$EXTRA
themepath=$EXTRA

[kq2agi]
description=國王密使 II(1985 AGI 原版)
engineid=agi
gameid=kq2
path=$GAMEROOT/KQ2
extrapath=$EXTRA
$MT32LINE

[kq2agdi]
description=國王密使 II(2002 AGS 重製版,英語語音中文字幕)
engineid=ags
gameid=kq2agdi
path=$GAMEROOT/KQ2VGA
extrapath=$EXTRA
translation=chinese
cht_font_realheight=true
EOF

# 直接讓玩家在終端機選版本再啟動對應 target。走 ScummVM 的圖形清單多一層,
# 玩家若不是從這支 .command 進來(直接雙擊 .app)就會看到空清單,不知道發生什麼事。
clear
echo "========================================"
echo "    請選擇要啟動的《國王密使 II》版本："
echo "========================================"
echo "  [1] 2002 AGS 重製版（英語語音中文字幕）"
echo "  [2] 1985 AGI 原版（像素風格）"
echo "========================================"
read -p "請輸入選單編號 [1 或 2，預設 1]: " CHOICE
case "$CHOICE" in
  2) TARGET="kq2agi";  echo "正在啟動：1985 AGI 原版…" ;;
  *) TARGET="kq2agdi"; echo "正在啟動：2002 AGS 重製版…" ;;
esac
echo

"$BIN" --config="$CFG" "$TARGET"
rc=$?
if [ $rc -ne 0 ]; then
  echo
  echo "ScummVM 結束時回報錯誤(代碼 $rc),上面的訊息可能說明了原因。"
  read -n1 -p "按任意鍵關閉…"
fi
LAUNCH
chmod +x "$WRAP/PLAY-KQ2-CHT.command"

cat > "$WRAP/修復-macOS.command" <<'FIX'
#!/bin/bash
cd "$(dirname "$0")"; echo "處理中…"
xattr -cr ScummVM.app 2>/dev/null
xattr -cr PLAY-KQ2-CHT.command 2>/dev/null
codesign --force --deep --sign - ScummVM.app 2>/dev/null && echo "已重簽。" || echo "(codesign 略過)"
echo "完成!接著雙擊 PLAY-KQ2-CHT.command 開始遊戲。"
read -n1 -p "按任意鍵關閉…"
FIX
chmod +x "$WRAP/修復-macOS.command"

cat > "$WRAP/ScummVM.app/Contents/Resources/README-cht.txt" <<'RM'
國王密使 II(King's Quest II)繁體中文化 — macOS 完整包,開箱即玩

內含中文化過的 ScummVM 引擎、中文資料、兩個版本的遊戲本體
(AGS 重製版含英語語音包與音樂包),以及 MT-32 ROM。

【第一次使用】
  先雙擊「修復-macOS.command」(去隔離 + ad-hoc 重簽),
  再雙擊 PLAY-KQ2-CHT.command 開始遊戲。
  未簽署的 app 若直接開會被 Gatekeeper 擋下。

【玩哪一版】
  PLAY-KQ2-CHT.command 會在終端機問你要玩哪一版:
    [1] 2002 AGS 重製版(英語語音中文字幕)
    [2] 1985 AGI 原版(像素風格)
  輸入 1 或 2 按 Enter 即可,路徑與中文設定都預先填好了。

【音樂】
  AGI 版已預設 Roland MT-32(包內附 ROM);AGS 重製版用自己的數位配樂。

譯名沿用第三波資訊《國王密使》PC22 中文說明書體系(KQ2 查無第三波中文版,
新名詞依 KQ1 glossary 延伸)。
RM

mkdir -p "$DIST"
echo ">> 打包 → $OUT"
tar czf "$OUT" -C "$WRAP" "ScummVM.app" "PLAY-KQ2-CHT.command" "修復-macOS.command"
ls -lh "$OUT"

echo ">> 驗收:full 包必須含遊戲資源(與 patch 包相反)"
# [雷] 先把清單收進變數再比對,別 `tar tzf ... | grep -q`:grep -q 一命中就關掉管線,
# tar 吃到 SIGPIPE 回非 0,在 set -o pipefail 下整條判成失敗——包是好的卻報「缺資源」。
LIST="$(tar tzf "$OUT")"
ok=1
printf '%s\n' "$LIST" | grep -q "VOL\.0"       || { echo "缺 AGI VOL.0"; ok=0; }
printf '%s\n' "$LIST" | grep -q "KQ2VGA\.exe"  || { echo "缺 AGS KQ2VGA.exe"; ok=0; }
printf '%s\n' "$LIST" | grep -q "speech\.vox"  || { echo "缺 speech.vox"; ok=0; }
printf '%s\n' "$LIST" | grep -q "1\.vf1"       || { echo "缺片頭影片"; ok=0; }
[ "$ok" = 1 ] && echo ">> OK:兩版資源+語音+片頭都在包內" || { echo "### full 包缺遊戲資源 ###"; exit 1; }
