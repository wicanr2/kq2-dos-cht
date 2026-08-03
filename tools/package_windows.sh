#!/usr/bin/env bash
# 把 mingw 交叉編譯出的 scummvm.exe 打包成 Windows x86_64 版(patch 或 full)。
# 做法同 package_appimage.sh:包內 scummvm.ini 預先定義 kq2agi/kq2agdi 兩個 target,
# .bat 啟動 `scummvm.exe --config=scummvm.ini` 開 Launcher 讓玩家選版本。
#
# 用法: tools/package_windows.sh <patch|full>
# 前置:build/mingw-tree/scummvm.exe(見 BUILD.md mingw 段)。
#
# KQ1 承襲的三個 [HARD](CRLF/.bat 純 ASCII/zip -UN=UTF8)全數保留,詳見各段註解。
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
REPO_ROOT="$(cd "$ROOT/.." && pwd)"
source "$ROOT/tools/pkg_common.sh"

MODE="${1:-}"
case "$MODE" in
  patch|full) ;;
  *) echo "用法: $0 <patch|full>" >&2; exit 1 ;;
esac

MINGW_IMG="${MINGW_IMG:-kq2-mingw}"
EXE="$ROOT/build/mingw-tree/scummvm.exe"
STAGE="$ROOT/build/win64-$MODE"

if [ "$MODE" = "full" ]; then
  DIST="$REPO_ROOT/dist-all"
  OUT="$DIST/KQ2-CHT-full-win64.zip"
else
  DIST="$REPO_ROOT/dist"
  OUT="$DIST/KQ2-CHT-patch-win64.zip"
fi

[ -f "$EXE" ] || { echo "!! 找不到 $EXE(先跑 mingw build,見 BUILD.md)"; exit 1; }

mkdir -p "$DIST"
rm -rf "$STAGE"; mkdir -p "$STAGE/extra"

echo ">> [$MODE] 複製 scummvm.exe + strip"
cp "$EXE" "$STAGE/scummvm.exe"
docker run --rm --name kq2-winpkg-strip -v "$STAGE:/s" "$MINGW_IMG" x86_64-w64-mingw32-strip /s/scummvm.exe

echo ">> [$MODE] 收集 mingw runtime DLL(SDL2.dll + libwinpthread-1.dll)"
docker run --rm --name kq2-winpkg-sdl2dll "$MINGW_IMG" cat /usr/x86_64-w64-mingw32/bin/SDL2.dll > "$STAGE/SDL2.dll"
docker run --rm --name kq2-winpkg-pthreaddll "$MINGW_IMG" cat /usr/x86_64-w64-mingw32/lib/libwinpthread-1.dll > "$STAGE/libwinpthread-1.dll"

echo ">> [$MODE] 放入中文資料(兩軌)"
cp -r "$ROOT/dist-cht/." "$STAGE/extra/"
cp "$ROOT/scummvm-src/gui/themes/scummremastered.zip" "$STAGE/extra/"

if [ "$MODE" = "full" ]; then
  stage_mt32_rom "$STAGE/extra" || true
  echo ">> [full] 放入整個 game/(AGI 1985 + AGS 重製含語音/音樂包)"
  mkdir -p "$STAGE/game"
  cp -r "$ROOT/game/." "$STAGE/game/"
fi

# scummvm.ini 模板:靜態 UTF-8 檔,.bat 只負責複製([HARD] 不可用 .bat echo 中文,
# cmd 的 code page 與 ScummVM 的 UTF-8 不可能同時滿足)。路徑一律相對。
INI_TMPL="$STAGE/extra/scummvm.ini.default"
{
  echo "[scummvm]"
  # GUI 語言鎖英文:上游繁中 GUI 翻譯是空的,自動挑語言常抓到簡體;
  # 遊戲清單的中文遊戲名由 ChtGuiFont 畫,不受 GUI 語言影響。
  echo "gui_language=en"
  echo "extrapath=extra"
  echo "themepath=extra"
  echo
  echo "[kq2agi]"
  echo "description=國王密使 II（1985 AGI 原版）"
  echo "engineid=agi"
  echo "gameid=kq2"
  echo "extrapath=extra"
  [ "$MODE" = "full" ] && echo "path=game/KQ2"
  [ -f "$STAGE/extra/MT32_CONTROL.ROM" ] && echo "music_driver=mt32"
  echo
  echo "[kq2agdi]"
  echo "description=國王密使 II（2002 AGS 重製版,英語語音中文字幕）"
  echo "engineid=ags"
  echo "gameid=kq2agdi"
  echo "extrapath=extra"
  echo "translation=chinese"
  echo "cht_font_realheight=true"
  [ "$MODE" = "full" ] && echo "path=game/KQ2VGA"
} > "$INI_TMPL"

# .bat:純 ASCII + CRLF + ASCII 檔名([HARD] 三件缺一不可)
printf '%s\r\n' \
  '@echo off' \
  'cd /d "%~dp0"' \
  '' \
  'rem First run: seed scummvm.ini from the UTF-8 template (Chinese game names live there).' \
  'if not exist "scummvm.ini" copy /y "extra\scummvm.ini.default" "scummvm.ini" >nul' \
  '' \
  'if not exist "scummvm.exe" (' \
  '  echo scummvm.exe not found. Extract the whole ZIP first, then run this file.' \
  '  pause' \
  '  exit /b 1' \
  ')' \
  '' \
  'scummvm.exe --config=scummvm.ini' \
  'if errorlevel 1 (' \
  '  echo.' \
  '  echo ScummVM exited with an error. The message above may explain why.' \
  '  pause' \
  ')' \
  > "$STAGE/PLAY-KQ2-CHT.bat"

if [ "$MODE" = "full" ]; then
  README_TITLE="完整包"
  README_EXTRA_LINE="中文資料（兩軌譯文、倚天字型、chinese.tra、MT-32 ROM（若隨附））"
  README_GAME_LINE=$'  game\\                           遊戲本體（AGI 1985 + AGS 重製含語音/音樂包，已內嵌）\n'
  README_HOWTO=""
  README_MT32="  已內附 ROM 時 scummvm.ini 會自動帶 music_driver=mt32（AGI 版）；AGS 重製版用自己的數位音樂,不需要 ROM。"
else
  README_TITLE="patch 包（不含遊戲本體）"
  README_EXTRA_LINE="中文資料（兩軌譯文、倚天字型、chinese.tra）"
  README_GAME_LINE=""
  README_HOWTO="本包不含遊戲資源。第一次執行後,清單裡兩個項目會顯示「找不到遊戲資料」,
請點選項目 →「編輯遊戲」→ 把「遊戲路徑」指到你的遊戲資料夾:
  AGI 1985 原版:指到含 OBJECT/WORDS.TOK/VOL.0 的資料夾
  AGS 重製版:指到含 KQ2VGA.exe 的資料夾(到 AGD Interactive 官網免費下載,
              語音包/音樂包裝進同一夾即有英語語音與數位配樂)
中文資料路徑(extrapath)、AGS 翻譯(translation=chinese)都已預先設定,不需另外調整。
"
  README_MT32="  本包未附 ROM(版權因素)。自備 MT32_CONTROL.ROM + MT32_PCM.ROM 放進 extra\\ 後刪掉 scummvm.ini 重開即自動偵測(AGI 版適用)。"
fi

printf '\xEF\xBB\xBF' > "$STAGE/README.txt"
cat >> "$STAGE/README.txt" <<TXT
國王密使 II（King's Quest II）繁體中文化 — Windows x86_64 $README_TITLE

【怎麼玩】
  1. 把整個 ZIP 解開到同一個資料夾(不要只解出 .bat 單獨執行)
  2. 雙擊 PLAY-KQ2-CHT.bat
  3. ScummVM 清單裡有兩個項目,挑一個雙擊:
       國王密使 II(1985 AGI 原版)
       國王密使 II(2002 AGS 重製版,英語語音中文字幕)

  .bat 只做兩件事:切到自己所在的資料夾、第一次執行時把 extra\\scummvm.ini.default
  複製成 scummvm.ini,然後啟動 scummvm.exe。若它閃一下就關掉,多半是 ZIP 沒有完整解開,
  這時 .bat 會停下來顯示訊息(按任意鍵才關閉)。

內容物:
  PLAY-KQ2-CHT.bat               啟動器(純 ASCII,避開 cmd.exe 編碼問題)
  scummvm.exe                    patched ScummVM(AGI Big5 繪字 + AGS 原生翻譯/倚天 TTF + MT-32 模擬)
  SDL2.dll / libwinpthread-1.dll  執行所需 runtime
  extra\\                         $README_EXTRA_LINE
$README_GAME_LINE
$README_HOWTO
若要用 Roland MT-32 音源(AGI 版推薦):
$README_MT32

設定檔路徑全部相對,整個資料夾搬到任何位置都能直接用。

repo(patch-only,不含遊戲資源/ROM):https://github.com/wicanr2/kq2-dos-cht
TXT

OUT_TMP="$OUT"
rm -f "$OUT_TMP"
echo ">> [$MODE] zip 打包(-UN=UTF8)"
( cd "$STAGE" && zip -qr -UN=UTF8 "$OUT_TMP" . )
echo ">> [$MODE] 完成: $OUT_TMP ($(du -h "$OUT_TMP" | cut -f1))"
