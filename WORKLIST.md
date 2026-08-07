# KQ2 中文化 WORKLIST / 決策紀錄

日期基準:2026-08-02 開工。

## 已完成

- [x] 兩軌偵測:AGI=`agi:kq2` 2.2(1987 DOS,非 booter);AGS=`ags:kq2agdi` v2.0(md5 吻合)
- [x] scummvm-src pinned `3d408ec3`,KQ1 AGI+GUI patch 套用、資源名改 `kq2_*`
- [x] kq2-build image(+libmad,否則 configure 安靜跳過 AGS)、kq2-capture、kq2-wine
- [x] AGS spike:`.tra`+TTF 零 patch 路線實證(見 docs/ags-cht-feasibility.md)
- [x] AGS v2.0 相容修正×2:viewless 角色 guard(cBfly view=-2)、字型 realheight 行距
  (config `cht_font_realheight`);dump hook(config `cht_dump_strings`)
- [x] AGI 抽字 1175+36 → KQ1 cross-apply 73 精確 → 9 批 sonnet 翻譯 → merge_check 全過
  → `dist-cht/`(translation.tsv Big5 + kq2_big5.fnt + kq2_gui.fnt)→ 實機驗證
  (狀態列/對話框/標題中文 OK,截圖 screenshots/agi_look.png、agi_title4.png)
- [x] AGI MT-32:`Falling back to MT32` 驗證過(ROM staging 改名慣例)
- [x] ETEN→TTF(`tools/build_eten_ttf.py`,13554 字形,em16/2units,upm 對齊 slot size 8
  → 16×15 像素完美);AGS 軌 `agsfnt0-8.ttf` 部署實測 OK
- [x] 語音+音樂包:wine(docker)實跑安裝程式解出 speech.vox/music.vox/mrf*.sp,
  ScummVM `Voice pack found` + `music.vox initialized` 驗證過
- [x] AGS 抽字:agsutils(scripts .strings + .asc)+ 引擎 dump hook(資料層 358 則)
  → skeleton 4126 句;cross-apply 命中僅 44(AGDI 全重寫,符合預期)

## 已完成(續)

- [x] AGS 批次翻譯 45 批全過(script/data 32 批 + room 模態 13 批,0 批被擋):
  最終表 **5,741 則、5,662 譯(98%)** → `chinese.tra` 862KB;譯名收斂 23 處
- [x] **crawl 驗證抓到漏模態**:room messages/hotspot/object 在 `.crm` 內
  (Avis Durgan 加密,script 抽取與資料層 dump 皆蓋不到)→ 引擎 dump hook 補抽
  5,510 則、去重 1,615 新句補翻(WORKLIST 教訓:AGS 文字有**三個來源**——
  compiled script strings、game data、room files,缺一不可)
- [x] 多行行距第二修:alfont 相容模式 RealHeight 低報(10),改用 VExtent 跨度(15)
  算 CompatHeight;多行訊息框實機驗證不疊行
- [x] AGI 深度驗證:look 敘述/道具/選單/F8 中英切換截圖全過;標題行置中
- [x] README.md 定稿(數字:AGI 1,211 則、AGS 5,741 句)
- [x] 推廣影片 `promo/out/kq2-cht-promo.mp4`(61 秒:金字標題卡→AGI 英中對照×2
  →AGS 三張→結尾卡;配樂=AGI MT-32 側錄 30s + AGS 重製曲側錄,均 ffprobe 驗非靜音)
- [x] patches/ 三份重導出(0002-ags 含相容修正×2 + config-gated dump hook)
- [x] dist-cht/ 齊備:AGI(translation.tsv + kq2_big5.fnt + kq2_gui.fnt)+
  AGS(chinese.tra + agsfnt0-8.ttf)

## 決策紀錄

1. **AGI 不用標題疊圖**:KQ2 AGI 的標題文字來自 LOGIC 訊息(translation 表即翻),
   疊圖反而出現兩個中文標題 → 移除 `.ovl`,改為譯文行補前導空格置中。
   (與 KQ1 不同:KQ1 標題是純美術字,才需要疊圖。)
2. **AGS 主選單維持英文美術**(known-issue):Introduction/Begin Game/Credits/
   Continue Game 四鈕為點陣圖,AGDI 授權下改圖資源不可入 repo、且經典風格保留合理;
   README 註明。若使用者要求再開 Designer 改圖工序。
3. **AGS 譯文用 UTF-8 非 Big5**(`.tra` encoding=utf-8,引擎原生支援);
   AGI 軌維持 Big5(引擎 patch 讀 Big5 字型)。字形兩軌同源(倚天 16×15)。
4. **Wierwood Forest=威爾伍德森林、gems=誕生/生長/死亡/氣之/水之寶石(總稱自然寶石)**
   等 AGDI 新名詞逐批回填 CONTEXT.md;merge 時以 converge_ags.tsv 收斂漂移。
5. **片頭 MPEG 卡死為容器無音訊裝置假象**,真機正常;headless 一律 SDL_AUDIODRIVER=dummy。
6. **AGI systemUI/F8**:KQ1 patch 原樣帶入(kq2_* 資源名),F8 中英切換沿用。

## 已完成(打包)

- [x] Linux AppImage patch 14M(dist/)+ full 151M(dist-all/);啟動器描述標點修正後重打
- [x] Windows mingw:kq2-mingw image(kq1-mingw + freetype/libmad/ogg/vorbis/libmpeg2 交叉靜態)
  → scummvm.exe(六旗標反查全開)→ patch 62M + full 210M;wine 實測:啟動器雙中文條目、
  AGI 開場中文、AGS 片頭影片與免責頁均正常
- [x] **片頭影片檔失而復得**:box 樹的 `1.vf1/2.vf2/3.vf3`(MPEG-PS)先前為 headless 測試
  被搬到 scratchpad `vf-backup/` 未還原 → 兩平台 full 包都缺片頭。wine 實跑官方安裝程式
  比對確認 byte-identical 後還原,full 包重打。(教訓:測試性搬移要記錄+還原)

## 決策紀錄(打包新增)

7. **mingw 三雷**:(a) sourceforge libmpeg2 載點 404 → Debian orig tarball;
   (b) libmpeg2 只編 library(libvo 的 video_out_dx.c 在 Win64 編不過)+
   `-D__CRT__NO_INLINE`(mingw string.h inline 造成 multiple definition);
   (c) **libmpeg2 MMX IDCT 在 Win64 實跑 page fault**(wine 崩潰 backtrace 定位
   idct_mmx.c)→ configure 後 sed 掉 ARCH_X86 走純 C 路徑。
8. **mingw-tree rsync 排除樣式要鎖定頂層**:`config.h`/`scummvm` 全域排除誤殺
   `engines/ags/lib/allegro/config.h` 等 12 個原始檔與 `engines/ags/engine/platform/scummvm/`
   整目錄 → comm 比對 scummvm-src 逐一補回。

## 已完成(repo + macOS CI + Release,2026-08-03)

- [x] GitHub repo `wicanr2/kq2-dos-cht` 建立、patch-only commit(commit 前掃禁品、
  三份 patch 與引擎樹 byte 級比對一致)
- [x] macOS CI 七輪迭代通關(全是「2004–2008 configure vs 2026 Xcode」雷,依序:
  libmad 舊 GCC 旗標 clang 不認 → vorbis 找不到自編 ogg(PKG_CONFIG_PATH)→
  vorbis `-force_cpusubtype_ALL` 舊 ld 旗標 → libmpeg2 `arm*)` 誤配 arm64 組語
  (加速全關走純 C,與 Win64 同決策)→ ports.mk STATICLIBPATH 寫死 homebrew
  (+libbz2.a stub)→ runner 自帶 arm64-only homebrew freetype 蓋掉 x86_64 連結測試
  (brew uninstall)。產出 universal 雙弧 .app,patch 驗收全過。
- [x] **Release v1.0 上線**:https://github.com/wicanr2/kq2-dos-cht/releases/tag/v1.0
  (win64 zip / Linux AppImage / macOS tar.gz+dmg 四 patch 包 + 推廣片)
- [x] dist-all/ 三平台 full 齊(win64 210M / Linux 151M / macOS 217M,均含兩軌遊戲+
  語音音樂包+片頭影片+MT-32 ROM)+ ENGINE.txt 指紋(macOS 取自 CI artifact 實體)

## 已完成(v1.1 修訂,2026-08-03,使用者指示)

- [x] **遊戲名改「國王密使」**(台灣通行譯名;人名地名仍沿 KQ1 PC22 體系)。
  AGI 重烘 Big5 表+字型、AGS 走 converge 表收斂(deploy 會從批次源重建 final,
  sed final 沒用——教訓:譯名改動一律進 converge 表)。啟動器/README/打包文案同步。
- [x] **AGS 字型改 12px 文泉驛點陣宋**(`tools/build_wqy12_ttf.py`,GPL+嵌入例外):
  320×200 下 16px 長旁白爆框;12px 六行旁白含留白全收納,實機驗證。
  三個字型雷:(a) AGS 相容模式 face_ascender=8,字形畫太高會上飄
  (bitmap_top 須 ≤8px);(b) fontforge em=ascent+descent,先設 f.em 再改 ascent
  會產出怪 upm → 非整數縮放筆畫破損;(c) VExtent 取 font-wide bbox,
  BDF 雜字集高字形會把行距從 12 撐到 19 → 碼位範圍過濾+像素硬裁。
- [x] deploy_ags_cht.sh 字型來源改 dist-cht 單一真相(舊路徑殘留 16px 造成
  「改了沒生效」假象)
- [x] 推廣片 v2(78s):四段引擎實機 x11grab 側錄(AGI 標題/王座廳魔鏡幻象、
  AGS 12px 字幕/帆船離港)取代靜態圖為主;標題卡改國王密使
- [x] Linux/Windows 重打包+驗收(禁品 0、反查缺件 0、wine 啟動器「國王密使 II」實機圖)

## 待辦(收尾餘項)

- [ ] AGS 長字串斷行混雜態靜態核對(deploy 後未跑完整 crawl 比對;實機抽查已過)
- [ ] 兩軌完整 playtest(玩家路徑走到通關;現況:AGI 開場/物品/選單、AGS 片頭/選單/
  開場對話實機驗證過)

## v1.0.1 修訂(2026-08-04,GitHub issue #1 回報三項)

回報者:wesley316-Guybrush(macOS 26.6,Apple Silicon)。三項各自的成因與修法:

- [x] **離開 ScummVM 時 segfault(AGI/AGS 兩軌都會)**。崩潰堆疊指到
  `~ChtGuiFont` → `~FontManager`,而 `~ChtGuiFont` 唯一碰到的指標就是 `_base`。
  成因是**同一顆字型有兩個擁有者**:`ThemeEngine::loadFont()` 內部的
  `loadScalableFont()`/`loadFont()` 開頭都會先問 `FontMan.getFontByName()` 拿快取,
  而 `GuiManager::screenChange()` → `_theme->refresh()` → `init()` → `loadTheme()`
  會讓整套字型再載一次;第二次拿回來的是上一輪已經包好的 `ChtGuiFont`,再包一層就有
  兩個 wrapper 都登記在 `FontManager::_ownedFonts`,結束時先刪內層(連同 base)、
  再刪外層 → 外層對已釋放的 base 再 delete。
  修法(兩層,把「兩個擁有者」這個類別整個消掉,不只堵一條路徑):
  ① 快取拿回來的字型不重複包裝;② `ChtGuiFont` 改成**只借用不擁有** base,
  base 另以 `<name>.chtbase` 登記給 FontManager,由它單一釋放。
  **[驗證界線]** headless Linux 跑「啟動器→進遊戲→回啟動器→離開」「F5 全域選單」
  「視窗改尺寸」等流程都沒能讓主題重載,因此**觸發條件只在 macOS 端成立、本機未重現**;
  上面是從堆疊+程式碼推出的機制,修法涵蓋所有會產生第二個擁有者的路徑。
- [x] **AGI 選單反白後字不見**。`drawBig5CharacterOnDisplay()` 早期把
  `background==0` 當透明不填底,而反白選單的意圖色正是「前景 15/背景 0」——原生
  `drawCharacterOnDisplay()` 對每個非字形像素都會寫 background(AGI 沒有透明字格),
  少了黑底,白字就落在白色選單盒上整個消失。改為一律填底。
  **[雷·差點寫成迴歸]** 直接改成「一律填底」會**弄壞物品欄**:那是文字模式畫面,
  `calculateTextBackground()` 在非 `gfxMode` 時一律回 0,真正的顏色在 `combined*` 裡,
  拿 `background=0` 去填會變成一頁白底上一條條黑棒。最終版在
  `displayBig5Character()` 依 `_game.gfxMode` 選欄位:圖形模式取 foreground/background,
  文字模式取 combinedForeground/combinedBackground。兩種模式都實機截圖驗過。
- [x] **AGI 選單關閉後畫面殘留**。`addMenu()`/`addMenuItem()` 的 `textLen`、
  `maxItemTextLen`、`column` 全是照**英文 byte 長度**算的,而中文是繪製時才換的:
  例「Quit  <Alt-Z>」14 欄、中譯「離開       <Alt-Z>」17 欄 → 多出 3 欄畫在選單盒外,
  關閉時 `render_Block()` 用盒寬還原,蓋不到那 3 欄(回報影片裡卡在畫面上的「Z>」)。
  修法:選單文字在**加入時**就換中譯,長度改算顯示欄寬(Big5 一字 1 欄);
  選單列截斷也改成以欄為單位(原本逐 byte 刪會把 Big5 字砍成半個)。
- [x] **macOS full 包啟動器**。回報者自己改了一份可用的 `PLAY-KQ2-CHT.command`,
  差異採納兩點:① 設定檔改成**每次啟動重寫**(舊版只在檔案不存在時寫,玩家搬過資料夾
  之後留下的絕對路徑就永遠是錯的,ScummVM 開起來是空清單且無錯誤訊息);
  ② 改成終端機選版本後**直接啟動對應 target**,不再多繞一層 ScummVM 圖形清單。
  回報者另加的 `gui_saveload_chooser=list`(迴避存檔選單崩潰)**沒有採納**——
  若那也是同一個字型擁有權問題,修完就不該再發生;留著反而會蓋掉驗證訊號。
- 同血統的碼 KQ3 一併修(KQ3 AGI 沒有選單系統,選單那條在該作是靜置的;
  繪字與 GUI 字型兩條都會生效)。KQ1 這次未動。

- [x] **Release v1.0.1 上線**:https://github.com/wicanr2/kq2-dos-cht/releases/tag/v1.0.1
  (三平台 patch 四檔 + 推廣片;dist-all/ 三平台 full 同步重打包)。
  驗收:六包 12/12 PASS(`tools/verify_packages.sh`,含正對照 selfcheck)、
  出貨 AppImage 實跑、Windows patch 包 wine 實跑、macOS binary 內含 `.chtbase`
  字串確認 CI 編到新碼。issue #1 已回覆但**保持開啟**,等回報者用 v1.0.1 驗
  「離開」與「存讀檔(用預設格狀選單,不加 gui_saveload_chooser=list)」。

## issue #2 修訂(2026-08-07):AGS 軌完全沒有語音

回報者:wesley316-Guybrush(macOS 26.6)。**不是語音包或 ScummVM 的問題,是 AGDI 的
腳本把「有翻譯檔」當成「純文字在地化」,自己把語音關掉,還順手鎖住開關。**

- **排除資料面**:照 ScummVM 的 `ReadSingleFileLib` 逐筆解 `speech.vox`/`music.vox`
  的 CLIB 索引(1,127 / 131 筆),每筆起始都是 `OggS`,索引結尾 + Σ大小 = 檔案大小,差 0。
- **定位**:在語音載入路徑加暫時性 log 重編 → `play_voice_speech(...) should=0 mode=0`,
  `mode=0` 是 `kSpeech_TextOnly`,引擎**連 .ogg 都沒去開**。
  → 回報者 log 裡的 `Could not create Vorbis stream (-132)` 與語音無關,是別條路徑的雜訊。
- **根因**(反編譯 `globalscript` 的 `game_start`):
  `if (IsTranslationAvailable()==0) { 有 vox 就 SetVoiceMode(1) } else { SetVoiceMode(0) }`。
  遊戲內切語音的兩個入口(`interface_click` GUI6/物件14、`on_key_press`)最外層條件
  同樣是 `IsTranslationAvailable()==0` → 掛著 `chinese.tra` 時按了沒反應。
- **[雷·第一版修錯地方]** 先做成「`game_start` 期間讓 `IsTranslationAvailable()` 回 0」,
  實測**完全沒效**:主選單所在的 room 288 進場時又跑一次同樣判斷,而且那條分支還
  `SetSpeechVolume(0)`。教訓:這種「條件散在多個房間腳本」的行為,攔某一個呼叫點沒有用,
  要攔的是**動作本身**。
- **定案修法**(`0002-ags-compat-kq2.patch`,`global_audio.cpp`):有語音包且掛著翻譯時,
  `SetVoiceMode(kSpeech_TextOnly)` 視為 `kSpeech_VoiceText`、`SetSpeechVolume(0)` 直接
  忽略。`cht_ags_voice_with_tra=false` 可退回原始行為。
  **刻意不改 `IsTranslationAvailable()`**:ROOM200/rooM289 等房間用它決定「播內建英文
  美術 credits 還是畫翻譯文字」,全域造假會讓中文 credits 退回英文美術。
- **[雷·差點漏掉] 存檔會把靜音狀態一起還原**。`speech_mode` 與 `speech_volume` 都寫在 AGS
  存檔裡,`DoAfterRestore` 照樣讀回來 → 只修「設定當下」的話,**有存檔的玩家換了新引擎依然
  沒有語音**(回報者就有存檔)。在 `DoAfterRestore` 一併套用同一套判斷;實測同期存檔
  `kq2agdi.999` 還原前 `mode=0 vol=0`、套用後 `mode=1 vol=255`。
  教訓:改「執行期狀態」的修正,一律要問這個狀態存不存進存檔。
- **驗收**:同一條 headless 腳本跑兩次(修正生效 vs `cht_ags_voice_with_tra=false`),
  `SDL_AUDIODRIVER=disk` 側錄比對——前 120 秒(片頭/選單/credits)兩次逐段 RMS 幾乎相同,
  對白開始後修正版 1449→3453、對照版 819→1586,**差 2~3 倍**,對應 log 裡 12 段語音
  `loaded=1`;同一輪截圖確認中文字幕與人像框正常(英文語音＋繁中字幕成立)。
- **順帶澄清**:`Failed to find RIFF header! / Unable to decode video '1.vf1'` 不是缺陷。
  ScummVM 對不認得的副檔名依序試 AVI→MPEG→Theora,那兩行是第一順位 AVI 猜錯的雜訊,
  MPEG 解碼器有接手成功(headless 截到 Tierra 動態 logo 可證)。
- **打包驗收**:出貨的 Linux full AppImage 重跑同一條側錄,對白段 1226→3403,與開發樹
  一致;Windows exe 與 zip 內的 exe 都含 `cht_ags_voice_with_tra`,wine headless 實跑
  辨識遊戲、`Voice pack found`、翻譯初始化均正常(停在片頭影片是容器無音訊裝置的
  已知假象,見決策 5);mingw 六旗標反查全開。
- **[小雷] 反查旗標別用 `grep "^USE_XXX = 1" config.mk`**(模板 ⑥ 步驟四的寫法):
  configure 對 MPEG2 寫的是 `USE_MPEG2=1`,沒有空格,這個 pattern 會誤報成「沒開」。
  用 `^USE_XXX ?= ?1`,或照 BUILD.md §3 改查 `config.h` 的 `#define`。

- [x] **Release v1.0.3 上線**:https://github.com/wicanr2/kq2-dos-cht/releases/tag/v1.0.3
  (三平台 patch 四檔 + 推廣片;dist-all/ 三平台 full 同步重打包,ENGINE.txt 指紋重算,
  macOS 那筆取自 CI run 31165730912 產出的 .app 本體)。
  驗收:六包 12/12 PASS(`tools/verify_packages.sh real`)+ selfcheck 正對照三條都叫得出來。
  issue #2 已回覆但**保持開啟**,等回報者用 v1.0.3 實機確認語音與字幕。
  **[雷] 第一輪 macOS CI 白跑**:存檔那條缺口是在 CI 快跑完時才發現的,artifact 不含它 →
  取消重跑,多花約 25 分鐘。教訓:CI 這種慢迴圈,要等本機驗收全部收斂再送。
