# 建置說明

全程 docker,不污染系統環境。KQ2 是雙軌:**AGI**(1985 原版,引擎 patch 繪字)+
**AGS**(2002 AGD Interactive 重製,走 AGS 原生 `.tra` 翻譯檔 + TTF 字型,引擎只帶三個相容修正)。

## 1. 準備 ScummVM 原始樹

本 repo 不含 ScummVM 原始碼,只放 patch。

```bash
bash tools/apply_patches.sh scummvm-src
```

等同手動:

```bash
git clone https://github.com/scummvm/scummvm.git scummvm-src
cd scummvm-src
git checkout "$(cat ../patches/UPSTREAM_COMMIT.txt)"
patch -p1 < ../patches/0001-agi-cht-kq2.patch     # AGI 軌(1985 原版)
patch -p1 < ../patches/0002-ags-compat-kq2.patch  # AGS 軌相容修正(見下)
patch -p1 < ../patches/0003-gui-cht-kq2.patch     # ScummVM 啟動器清單的中文遊戲名
cp ../patches/chtfont.h ../patches/chtfont.cpp gui/
```

`chtfont.{h,cpp}`(GUI 字型)是新增檔案,patch 裡沒有,要整檔複製。

AGS 軌的 0002 patch 只有四個相容修正 + 一個 config-gated dump hook,**不含任何翻譯內容**:
- viewless 角色 guard(AGDI 用 view=-2 的隱形角色,上游 assert 會炸)
- TTF 行距:`cht_font_realheight=true` 時 CompatHeight 用字型 VExtent 跨度(倚天 TTF
  的 alfont 相容模式 RealHeight 低報,多行訊息框疊行)
- 掛翻譯檔時保住官方語音:AGDI 把「有 .tra」等同「純文字在地化」,`game_start` 與標題
  房間都會 `SetVoiceMode(0)` + `SetSpeechVolume(0)`,而遊戲內兩個切換入口又被同一個
  `IsTranslationAvailable()` 條件擋住,玩家救不回來 → 有語音包時婉拒這兩個呼叫
  (`cht_ags_voice_with_tra=false` 回到原始行為)
- AssetManager 尾端 fallback 到 ScummVM SearchMan(`chinese.tra`/`agsfnt*.ttf` 可放
  extrapath,不必塞進玩家遊戲夾)
- `cht_dump_strings=true` 時 dump 全字串(重生翻譯 skeleton 用,玩家用不到)

## 2. 建 docker 映像

```bash
docker build -t kq2-build   -f docker/Dockerfile.build   docker/   # Linux(含 libmad)
docker build -t kq2-mingw   -f docker/Dockerfile.mingw   docker/   # Windows 交叉(需先有 kq1-mingw 或自行改 FROM)
docker build -t kq2-capture -f docker/Dockerfile.capture docker/   # headless 截圖驗證
docker build -t kq2-wine    -f docker/Dockerfile.wine    docker/   # wine(解安裝包/驗 Windows 包)
```

**[雷] libmad 是 AGS 引擎的 configure 硬依賴**(`engines/ags/configure.engine` deps
"16bit mad"):缺了 configure 照樣成功,但 AGS 引擎被**安靜跳過**。同理 FreeType 缺了
AGS 的 TTF 渲染(alfont)整包不編,中文字型載不進去。編完務必反查(見 §3)。

## 3. 編譯

### Linux

```bash
docker run --rm --name kq2-build-run -v "$PWD/scummvm-src:/src" -w /src kq2-build bash -c \
  './configure --disable-all-engines --enable-engine=agi,ags --disable-detection-full && make -j"$(nproc)"'
```

**不要加 `--disable-mt32emu`**(AGI 軌 MT-32 音樂)。編完反查(configure 找不到庫只會
安靜關掉,exe 照樣編得出來):

```bash
grep -E "define (USE_MT32EMU|USE_MAD|USE_FREETYPE2|USE_OGG|USE_VORBIS|USE_MPEG2)" scummvm-src/config.h
grep -E "^ENABLE_(AGI|AGS)" scummvm-src/config.mk    # 兩個都要在
```

### Windows(mingw 交叉)

```bash
rsync -a --exclude=.git --exclude='*.o' --exclude='*.d' scummvm-src/ build/mingw-tree/
docker run --rm --name kq2-mingw-conf -v "$PWD/build/mingw-tree:/src" -w /src kq2-mingw bash -c \
  './configure --host=x86_64-w64-mingw32 --disable-all-engines --enable-engine=agi,ags --disable-detection-full'
docker run --rm --name kq2-mingw-make -v "$PWD/build/mingw-tree:/src" -w /src kq2-mingw make -j"$(nproc)"
```

反查同上(`build/mingw-tree/config.h`)。踩過的雷都焊在 `docker/Dockerfile.mingw` 註解裡:
libmpeg2 載點/只編 library/`__CRT__NO_INLINE`/**MMX IDCT 在 Win64 會 page fault
(sed 掉 ARCH_X86 走純 C)**。rsync 排除樣式別用裸的 `config.h` 或 `scummvm`——
會誤殺 `engines/ags/lib/allegro/config.h` 與 `engines/ags/engine/platform/scummvm/`。

### macOS

只能在 macOS host build,走 GitHub Actions(`.github/workflows/build-macos.yml`):

```bash
git ls-remote origin main                # 先確認 remote HEAD 已是要編的 commit
gh workflow run build-macos.yml --ref main
gh run watch <run-id> --exit-status      # 指令尾別接 echo/pipe,exit code 會被蓋掉
gh run download <run-id> -D /tmp/ci-mac  # 產出 patch 版(引擎+中文資料,無遊戲)
```

AGS 軌五個依賴庫(freetype/mad/ogg/vorbis/mpeg2)在 runner 上每弧自編靜態,
libmad/libmpeg2 的 2004 年 config.guess 不認識 arm64-apple,workflow 會拿 freetype
tarball 內附的新版蓋掉再 configure。

## 4. 產出中文資料

```bash
bash tools/build_cht.py            # AGI:translation.tsv(Big5)+ kq2_big5.fnt + kq2_gui.fnt
bash tools/deploy_ags_cht.sh       # AGS:merge→收斂→chinese.tra(UTF-8)+ 部署
python3 tools/build_eten_ttf.py    # 倚天 16×15 → agsfnt*.ttf(需 fontforge,產物已在 dist-cht/)
```

產物都在 `dist-cht/`。倚天字型原始檔放 `tools/assets/eten/`,未入庫。
AGS 字串 skeleton 可用引擎 dump hook 重生(`cht_dump_strings=true`,三個來源:
compiled script strings、game data、room `.crm` messages——缺一不可)。

## 5. 打包

```bash
bash tools/package_appimage.sh patch    # → dist/(GitHub Release)
bash tools/package_appimage.sh full     # → dist-all/(含遊戲與 ROM,僅本機)
bash tools/package_windows.sh patch
bash tools/package_windows.sh full
```

macOS patch 版由 CI 直接產出(`tools/package_macos_data.sh` 注入中文資料);
full 版本機注入(`tools/package_macos_full.sh`)。

驗收硬規則:patch 包**必不含** `VOL.*`/`LOGDIR`/`KQ2VGA.*`/`*.vox`/`*.vf?`/`*.ROM`;
full 包**必含**兩軌遊戲資源;用 `dist-cht/` 清單反查缺件,別只看包裡有什麼。
