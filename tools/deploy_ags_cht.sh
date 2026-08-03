#!/bin/bash
# AGS 軌中文資料重建 + 部署:批次驗證合併 → 收斂 → chinese.tra → 疊進遊戲夾。
# 用法:tools/deploy_ags_cht.sh(在 workplace/ 下執行)
set -euo pipefail
cd "$(dirname "$0")/.."

python3 tools/merge_check_ags.py translation/ags_batch translation/ags_done translation/ags_merged.tsv

# 全域收斂(譯名漂移)
python3 - <<'EOF'
conv = []
for l in open('translation/converge_ags.tsv', encoding='utf-8'):
    if l.startswith('#') or '\t' not in l:
        continue
    a, b = l.rstrip('\n').split('\t', 1)
    conv.append((a, b))
n = 0
lines = []
for line in open('translation/ags_merged.tsv', encoding='utf-8').read().split('\n'):
    if '\t' in line:
        en, zh = line.split('\t', 1)
        z0 = zh
        for a, b in conv:
            zh = zh.replace(a, b)
        if zh != z0:
            n += 1
        line = en + '\t' + zh
    lines.append(line)
open('translation/ags_merged.tsv', 'w', encoding='utf-8').write('\n'.join(lines))
print(f'收斂 {n} 行')
EOF

# 併 cross-apply 命中成完整表(skeleton = script/data 模態 + room 模態)
awk -F'\t' '$1!=$2' translation/ags_prefilled.tsv > translation/ags_hits.tsv || true
awk -F'\t' '$1!=$2' translation/ags_rooms_prefilled.tsv > translation/ags_rooms_hits.tsv 2>/dev/null || true
cat translation/skeleton_ags_all.tsv translation/skeleton_ags_rooms.tsv 2>/dev/null \
    > translation/skeleton_ags_combined.tsv
python3 tools/merge_translations.py translation/skeleton_ags_combined.tsv \
    translation/ags_final.tsv translation/ags_merged.tsv translation/ags_hits.tsv \
    translation/ags_rooms_hits.tsv

# 編 .tra(uid/名稱對 KQ2VGA v2.0)
python3 tools/build_ags_tra.py translation/ags_final.tsv -o dist-cht/chinese.tra \
    --game-uid 1025889151 --game-name "King's Quest II"

# 部署:tra + 中文 TTF(蓋 0-8 全字型槽)。
# [雷] 字型單一真相是 dist-cht/(2026-08-03 改 12px 文泉驛後,這裡曾殘留舊路徑
# extract/eten15.ttf 造成遊戲目錄一直是 16px 舊字)。
cp dist-cht/chinese.tra game/KQ2VGA/
for n in 0 1 2 3 4 5 6 7 8; do cp "dist-cht/agsfnt$n.ttf" "game/KQ2VGA/agsfnt$n.ttf"; done
echo "部署完成:game/KQ2VGA/chinese.tra + agsfnt0-8.ttf(源:dist-cht)"
