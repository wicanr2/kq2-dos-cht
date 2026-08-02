# AGS 軌(KQ2VGA / kq2agdi)繁中化可行性 spike

日期:2026-08-02。對象:AGD Interactive《Romancing the Stones》v2.0(AGS 2.x 遊戲資料,
跑在 ScummVM `engines/ags`(AGS 3.x runtime 移植)上)。原始碼基準:pinned upstream `3d408ec3`。

## 結論(實機已驗)

**路線 (a) 「原生 `.tra` + 散檔 TTF 字型」成立,中文化本體零引擎 patch。**
實機證據(2026-08-02,headless Xvfb + docker):

- 自產 `chinese.tra`(`tools/build_ags_tra.py`,UTF-8 值 + `encoding=utf-8`)成功載入:
  log `Translation initialized: chinese (format: utf-8)`;GameUid=1025889151 驗證通過。
- 遊戲夾丟 `agsfnt0..4.ttf`(單一 face 的 CJK TTF)即蓋掉內建 WFN 字型。
  **注意:TTC 集合檔(如 uming.ttc)alfont 載不進、會默默 fallback WFN——要用單 face TTF**
  (實測用 `MoeStandardSong.ttf` 成功)。
- 混雜態證明:`Display()` 對話框顯示「無法播放影片『1.vf1』」(翻譯命中 + `%s` 參數
  保留 + CJK 繪字全通,截圖 `screenshots/cht_box.png`);未翻字串照常英文。
- **主選單(Introduction/Begin Game/Credits/Continue Game)是點陣圖美術**,不走繪字——
  要中文化屬改圖範疇(⑦ Designer subagent),不影響文字管線結論。

但 v2.0 遊戲資料在 ScummVM 需要**兩個引擎相容性修正**(與中文化無關,是「跑得動」問題,
見「引擎相容性」節)——patch `0002-ags-*.patch` 不會是零,而是這兩個小修正。

## 已查證(引用原始碼,均為 `engines/ags/`)

### 1. 翻譯檔怎麼載入/選擇
- `engine/main/config.cpp:358-363`:翻譯選擇讀 ScummVM 遊戲 domain 的 **`translation=<名稱>`**
  config key(或 CLI `--language` 自動對遊戲夾內 `*.tra` 檔名做比對,
  `metaengine.cpp getGameTranslations()` 列舉)。→ **不必換 exe**(西語版「另一顆 exe」
  是 DOS 時代做法,ScummVM 下用 config 即可)。
- `engine/ac/translation.cpp init_translation()`:開 `<名稱>.tra` → `TestTraGameID` →
  `ReadTraData`。
- `tra_file.cpp TestTraGameID`:**GameUid==0 且 GameName 空白時直接跳過驗證**;
  填了就要與遊戲一致。

### 2. `.tra` 二進位格式(可自產,不依賴 AGS Editor)
- 簽名 `"AGSTranslation\0"`(15 bytes,`tra_file.cpp:33`)。
- Block:GameID(int32 uid + 加密字串)、Dict(成對加密字串,空對結尾)、
  TextOpts(3×int32:NormalFont/SpeechFont/RightToLeft)、`ext_sopts`(StringMap,
  放 `encoding=utf-8`)、EOF=int32 -1。
- 字串加密 = AGS 傳統 `encrypt_text`(**"Avis Durgan" XOR**,與 AGI 同金鑰)。
- 引擎內就有 `WriteTraData` 對照組;Python 產生器照抄格式即可,round-trip 可驗。

### 3. 文字編碼管線:UTF-8 原生支援
- `translation.cpp:107-114`:`.tra` 的 `ext_sopts` 帶 `encoding=utf-8` → `set_uformat(U_UTF8)`。
- `lib/allegro/unicode.cpp`:整條管線(ugetc/ugetx/uwidth…)按 uformat 插拔,U_UTF8 用
  utf8_getc 逐**碼點**迭代(上限 4 bytes)。
- **→ 譯文用 UTF-8(不是 Big5)**。Big5 只存在於 AGI 軌;AGS 軌值直接 UTF-8 中文。
- key 轉換(`translation.cpp:121-141`):UTF-8 tra + ANSI 遊戲時把 dict key 轉回遊戲編碼;
  我們的 key 是純 ASCII 英文,轉換為 no-op,無 gameencoding hint 也只是 warning。

### 4. 字型:散檔 TTF 優先於遊戲內建 WFN
- `shared/font/fonts.cpp load_font_size()`:**先試 `ttfRenderer`(`agsfnt<N>.ttf`)、
  失敗才 `wfnRenderer`(`agsfnt<N>.wfn`)**。
- `asset_manager.cpp:58 SetSearchPriority(kAssetPriorityDir)`:**遊戲夾散檔優先於包內資源**。
- → 把 CJK TTF 命名為 `agsfnt<N>.ttf` 丟遊戲夾即蓋掉該字型槽,零 patch。
- TTF 渲染走 alfont(FreeType),按碼點取字形 → CJK 字形取決於 TTF 內容。
- `.tra` TextOpts 還能改 NormalFont/SpeechFont 槽號(不需要時填 -1)。

### 5. 斷行:CJK 無空格也會逐字元 wrap
- `shared/font/fonts.cpp split_lines()`:全程 `ugetx/ugetc/usetc`(uformat-aware,
  UTF-8 下不會切在多位元組中間);超寬且無空格時 **fallback 按前一字元切**
  (「single very wide word, display as much as possible」)→ 中文長句自動逐字斷行。
- ⓪-2 擔心的「按 byte 算 wrap」在 ScummVM ags 不成立(那是 AGS 2.x 原生 runtime 的事,
  ScummVM 是 3.x runtime 統一管線)。

## 引擎相容性(v2.0 資料 × ScummVM ags 的兩個雷,均已定位)

1. **[已修] viewless 角色越界 crash**:遊戲資料含一隻 `cBfly`(Butterfly)角色
   `view=-2, room=-1, on=1`(逐角色 dump 過,全部角色只有牠 view<0——是 AGDI 資料
   本來如此,AGS 2.54 當年容忍)。ScummVM `CharacterInfo::FixupCurrentLoopAndFrame`
   對 view<0 無 guard → `views[view]` assert 崩潰;上游 AGS master 同型函式對 view<0
   是 quitprintf(一樣跑不動)。修法:函式開頭 `if (view < 0) return;`
   (對齊 2.54 寬容行為,一行)。已進本專案 scummvm-src,可考慮回饋 upstream。
2. **[環境現象,真機無礙] MPEG 片頭在無音訊裝置環境卡死**:`1.vf1/2.vf2/3.vf3` 是
   MPEG-1+MP2(0.16s/22s/62s,AGDI 片頭)。ScummVM 有 MPEGPSDecoder(libmpeg2 =
   `USE_MPEG2` ✓)+ MP2(libmad ✓),影片實際能播(TIERRA logo 實截成功)。但
   `play_video` 的結束條件等音軌 drain——**容器內 ALSA 開不起來時音軌永不結束 → 永久
   卡黑畫面**,且 script 給 `skip=VideoSkipNone` 按鍵也跳不掉。headless 一律
   `SDL_AUDIODRIVER=dummy` 即正常;真機有音訊裝置不受影響。
   dev 快速迭代:把 `.vf*` 移出遊戲夾(每支彈一個「Unsupported video」框,Return 關掉)。

## 已驗事實(實機)

- 偵測:`ags:kq2agdi`(md5 `3ee3a016…`/65,743,584 = v2.0 條目)✓。
  遊戲資料 version 21、Compiled with 2.54、GameUid=1025889151、GUI version 102、320×200。
- 主選單完整進得去(截圖 `screenshots/menu2_e.png`),MIDI 配樂有出(AdLib)。
- 首輪 build 教訓:kq1-build image 缺 **libmad** 時 configure **安靜跳過 AGS 引擎**
  (「configure 找不到函式庫只會安靜關掉」再應驗)→ `kq2-build` image = kq1-build + libmad0-dev。

## 待辦(implementation phase)

1. **全字串 dump 管線**:候選 agsutils(rofl0r,docker 內用)抽 GUI/全域訊息/dialog/
   script 字串產 `.trs` skeleton;或短期在 `get_translation` 掛暫時 dump hook(僅開發用,
   不進 patch)。**假設待驗:agsutils 對 AGS 2.x 資料格式的覆蓋度。**
2. **字型美術與字級**:smoke 測試 MoeStandardSong.ttf 顯示偏擠(TTF 以字槽原 size 渲染)。
   方向:倚天字模轉單 face TTF(或 bitmap-strike)+ 逐槽驗字級;
   **假設待驗:alfont 對 bitmap-strike TTF 的支援、各字型槽實際 size**。
3. **主選單/標題中文化 = 改圖**(sprite/room 背景點陣),交 Designer subagent(⑦);
   AGDI 授權下改過的圖資源一樣不入 repo。
4. **語音/音樂包**(rulebook 84 talkie):`kq2speechpack.exe`/`KQ2MUSICPACK.EXE` 解包疊進
   遊戲夾;`engine.cpp:296-306` 顯示 speech.vox(`voice` filter)是標準搜尋路徑。
5. **玩家啟用方式定案**:config 寫 `translation=chinese`(啟動器腳本代寫),或驗
   `--language` 自動比對檔名這條(config.cpp 的比對規則);F8 中英切換 AGS 軌無現成
   hook,若要做屬引擎 patch,先不承諾。

## 對工作量的含意

- AGS 軌交付物 = `chinese.tra` + `agsfnt<N>.ttf` + config 一行(全屬中文資料)+
  引擎相容修正(`0002-ags-*.patch`,目前一行)。patch-only 打包乾淨。
- 翻譯量體 = `.trs` dump 出來後才知道(AGDI 重製大改劇情,預期遠大於 AGI 版 1985 文本)。

## 工具與流程(本次已建)

- `tools/build_ags_tra.py`:TSV → `.tra`(格式/加密照 `tra_file.cpp`,實機 round-trip 驗過)。
- `docker/Dockerfile.build`(kq2-build)、`docker/Dockerfile.capture`(kq2-capture):
  headless 擷取 = Xvfb + `SDL_AUDIODRIVER=dummy` + xdotool(XTEST 不帶 --window)。
- 實機證據截圖:`screenshots/cht_box.png`(中文對話框)、`menu2_e.png`(主選單)、
  `vtest_18.png`(TIERRA 片頭 MPEG 有播)。
