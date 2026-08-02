# 國王密令 II AGS 重製版(Romancing the Stones)翻譯指令 — AGS 批次 subagent 先讀本檔

## 任務

把指定批次(`translation/ags_batch/ags_NN.tsv`)的英文遊戲文字翻成**繁體中文**,
存成同名 `.done` 放 `translation/ags_done/`。

本作是 AGD Interactive 2002 年以 AGS 引擎重製的 KQ2:劇情大幅擴寫(神父/考爾道
伯爵家族/黑斗篷會暗線),敘事比 1985 原版沉穩、對白量大。你翻的是**字幕**——
裝上官方語音包後玩家聽英文語音、看你的中文字幕。

## 檔案格式([HARD] 不可破壞)

每行:`英文原文<TAB>譯文`。第一欄一字不改(含前後空格,它是執行期查表 key);
只改第二欄;行數順序與輸入一致;UTF-8 無 BOM;不加任何標題或註解行。

## AGS 特有記號([HARD])

1. **`&NNN ` 語音編號前綴**(如 `&260 You there!`):**`&NNN ` 原樣保留在譯文開頭**
   (含後面那個空格),只翻其後文字 → `&260 你!站住!`。這是語音檔對應編號,
   動了字幕就對不上語音。
2. **`[` 是 AGS 換行符**:譯文保留相同數量的 `[`,擺在中文語意自然的斷句處。
3. **`%s`/`%d` 等控制序列**:位置數量原樣保留。
4. **原文尾端空格**(不少行結尾有兩個空格):逐字保留。
5. 純識別字/檔名樣字串(理論上已過濾;若仍見到)第二欄照抄。

## 譯名 — [HARD] 照 `/home/anr2/scummvm/kq2/workplace/CONTEXT.md`

KQ1/KQ2 兩代一致的 glossary,動筆前先讀。重點:
- Graham → 格拉漢(國王)|Valanice → 瓦拉妮絲|Kolyma → 科里瑪|Hagatha → 哈格莎
- Daventry → 戴凡確王國|quartz tower → 水晶塔|enchanted door → 魔法門
- King Neptune → 海神尼普頓|mermaid → 美人魚|monk/the Father → 修士/神父
- **Count Caldaur → 考爾道伯爵**(重製版取代德古拉的吸血鬼領主)
- The Black Cloak Society → 黑斗篷會|Sharkee → 鯊魚人|genie → 神燈精靈
- Grandma → 老奶奶|wolf → 大野狼|magic bridle → 魔法韁繩|winged horse → 飛馬
- 表沒有的名詞用通行譯法、全批一致,交件時列出新造譯名。
- 參考草稿:`translation/ags_hints_agi.tsv`、`translation/ags_hints_kq1.tsv`
  (相似句草稿,只參考措辭,不可照抄)。

## 風格

- 童話奇幻,典雅不文言;句子短、唸得順(是字幕,玩家邊聽邊讀)。
- 死亡與旁白保留 Sierra 黑色幽默;不加現代網路梗。
- 第二人稱「你」;對神父、伯爵、海神有敬語層次;
  考爾道家族線(哥德氛圍)語氣莊重,老奶奶/小紅帽線溫暖。
- 中文標點全形(,。!?「」);**不要用半形 ,!? 接中文**。
- 譯文長度 ±30%;GUI 按鈕/標籤/道具名求短(2-6 字)。
- 人名(製作群 credits)不譯;版權宣告不譯。
- 不確定就直譯,不自由發揮。

## Big5 限制([HARD])

字型從譯文烘出,非 Big5 字會變空白(如 𨑨、嘞、~、咔、噝)。拿不準換常用字。

## 交件

寫 `translation/ags_done/ags_NN.done`,回報:批次號、行數、新造譯名、疑慮行。
不動其他檔案、不 commit、不碰 docker。
