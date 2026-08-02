#!/usr/bin/env bash
# 把 macOS CI(.github/workflows/build-macos.yml)產出的「空引擎」ScummVM.app,
# 注入 KQ2 繁中資料(dist-cht/ 全部:兩軌譯文+字型+chinese.tra)+ README,
# 重新打包成可交付檔。在 CI runner 內跑(bash 內建即可,不需 docker/python)。
#
# 用法:tools/package_macos_data.sh <engine.tar.gz 或 .app 路徑> <輸出目錄>
#
# 交付原則(硬):.app 只含 patched 引擎 + 中文資料;原遊戲資源與 MT-32 ROM 絕不塞入。
# [雷] 注入清單要含 dist-cht/ 的「全部」檔案——漏檔的軌就沒中文(KQ4 漏 .ovl 踩過)。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SRC="${1:?用法: package_macos_data.sh <engine.tar.gz|.app> <輸出目錄>}"
OUT="${2:?需指定輸出目錄}"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

if [ -d "$SRC" ] && [[ "$SRC" == *.app ]]; then
  cp -R "$SRC" "$WORK/ScummVM.app"
else
  tar xzf "$SRC" -C "$WORK"
fi
APP="$(find "$WORK" -maxdepth 2 -iname '*.app' -type d | head -1)"
[ -n "$APP" ] || { echo "!! 在 $SRC 裡找不到 .app" >&2; exit 1; }

CHT_DIR="$APP/Contents/Resources/cht-data"
echo ">> 注入中文資料 → $CHT_DIR"
rm -rf "$CHT_DIR"; mkdir -p "$CHT_DIR"
[ -f "$ROOT/dist-cht/translation.tsv" ] || { echo "!! 找不到 $ROOT/dist-cht/translation.tsv" >&2; exit 1; }
[ -f "$ROOT/dist-cht/chinese.tra" ]     || { echo "!! 找不到 $ROOT/dist-cht/chinese.tra(AGS 軌)" >&2; exit 1; }
cp "$ROOT"/dist-cht/* "$CHT_DIR/"
echo ">>    staged $(ls "$CHT_DIR" | wc -l) 個中文資料檔:"
ls "$CHT_DIR"

cat > "$APP/Contents/Resources/README-cht.txt" <<'EOF'
國王密令 II(King's Quest II)繁體中文化 — macOS 版

本 .app 只含中文化過的 ScummVM 引擎與中文資料,不含遊戲本身。
AGI 1985 原版請自備;AGS 重製版(Romancing the Stones)到 AGD Interactive
官網(www.agdinteractive.com)免費下載,語音包/音樂包裝進同一資料夾即有
英語語音與數位配樂。

一、第一次執行
   macOS 會擋未簽署的程式。在終端機執行一次:
     xattr -dr com.apple.quarantine /Applications/ScummVM.app
   (或把 .app 放到你要的位置後對該路徑執行)

二、加入遊戲
   1. 開啟 ScummVM.app → 「加入遊戲」
   2. AGI 1985 原版:選含 OBJECT / WORDS.TOK / VOL.0 的資料夾
      AGS 重製版:選含 KQ2VGA.exe 的資料夾
   3. 加入後點該遊戲 →「遊戲選項」→「路徑」分頁 →「額外路徑」指到
      ScummVM.app/Contents/Resources/cht-data
      (在 Finder 對 .app 按右鍵「顯示套件內容」可進去)

三、中文怎麼啟用
   - AGI(1985):不要設語言,維持英文即可。AGI 靠「找得到 kq2_big5.fnt」
     來啟用中文;設成非英文語言反而會讓遊戲開不起來。
   - AGS(重製版):做完步驟二後,關掉 ScummVM,用文字編輯器開設定檔
       ~/Library/Preferences/ScummVM Preferences
     找到 [kq2agdi] 段(名稱依你加入時的 ID),加兩行:
       translation=chinese
       cht_font_realheight=true
     存檔重開即是繁中字幕(裝了語音包則英語語音+繁中字幕)。

四、MT-32 音樂(選用,AGI 版)
   自備 MT32_CONTROL.ROM 與 MT32_PCM.ROM 放進遊戲資料夾,
   音效選項選 Roland MT-32。AGS 重製版用自己的數位音樂,不需要 ROM。

譯名沿用第三波資訊《國王密令》PC22 中文說明書體系(KQ2 查無第三波中文版,
新名詞依 KQ1 glossary 延伸,詳見 repo README 譯名考古章節)。
repo:https://github.com/wicanr2/kq2-dos-cht
EOF

mkdir -p "$OUT"
tar czf "$OUT/KQ2-CHT-patch-macos-universal.tar.gz" -C "$WORK" "$(basename "$APP")"
if command -v hdiutil >/dev/null 2>&1; then
  hdiutil create -volname "KQ2-CHT" -srcfolder "$APP" -ov -format UDZO \
    "$OUT/KQ2-CHT-patch-macos-universal.dmg"
fi
ls -la "$OUT"

echo ">> 驗收:包內不得有任何遊戲資源"
if find "$OUT" -maxdepth 1 -type f -name '*.tar.gz' | while read -r f; do tar tzf "$f" 2>/dev/null; done | \
   grep -iE "VOL\.[0-9]|LOGDIR|PICDIR|VIEWDIR|SNDDIR|WORDS\.TOK|KQ2VGA\.(exe|0)|\.vox$|\.vf[0-9]$|\.ROM$"; then
  echo "### 包內含遊戲資源,不可發布 ###"; exit 1
fi
echo ">> OK:只有引擎與中文資料"
