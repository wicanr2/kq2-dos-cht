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
