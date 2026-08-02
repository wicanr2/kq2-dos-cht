#!/usr/bin/env python3
"""AGS 批次驗證 + 合併(對齊 merge_check.py,但驗 AGS 特有記號)。

驗證(任一不過就擋下該批):
  1. 行數與 batch/*.tsv 相同
  2. 第一欄英文 key 逐行 byte-identical
  3. `&NNN ` 語音前綴:譯文開頭與原文完全一致(含空格;`&156,` 這類異形也照原樣)
  4. `[` 換行符數量一致
  5. `%` 控制序列數量順序一致
  6. 譯文 UTF-8 合法(AGS 軌用 UTF-8,不驗 Big5)
用法:merge_check_ags.py <batch_dir> <done_dir> <out.tsv>
"""
import glob
import os
import re
import sys

CTRL = re.compile(r"%[-0-9.]*[a-zA-Z]")
VOICE = re.compile(r"^(&\d+[ ,]?)")


def load(path):
    rows = []
    for line in open(path, encoding="utf-8"):
        line = line.rstrip("\n")
        if not line:
            continue
        if "\t" in line:
            en, zh = line.split("\t", 1)
        else:
            en, zh = line, ""
        rows.append((en, zh))
    return rows


def main():
    batch_dir, done_dir, out_path = sys.argv[1:4]
    merged = {}
    bad = 0
    for bpath in sorted(glob.glob(os.path.join(batch_dir, "ags_*.tsv")) + glob.glob(os.path.join(batch_dir, "agsr_*.tsv"))):
        name = os.path.basename(bpath).replace(".tsv", ".done")
        dpath = os.path.join(done_dir, name)
        if not os.path.exists(dpath):
            print(f"  {name}: 缺檔,跳過")
            continue
        b = load(bpath)
        d = load(dpath)
        if len(b) != len(d):
            print(f"✗ {name}: 行數 {len(b)}!={len(d)},整批擋下")
            bad += 1
            continue
        errs = []
        for i, ((ben, _), (den, dzh)) in enumerate(zip(b, d), 1):
            if ben != den:
                errs.append(f"{name}:{i} key 不符")
                continue
            mv = VOICE.match(ben)
            if mv and not dzh.startswith(mv.group(1)):
                errs.append(f"{name}:{i} 語音前綴 {mv.group(1)!r} 未保留")
            if ben.count("[") != dzh.count("["):
                errs.append(f"{name}:{i} [ 數量 {ben.count('[')} vs {dzh.count('[')}")
            if CTRL.findall(ben) != CTRL.findall(dzh):
                errs.append(f"{name}:{i} 控制序列不符 {CTRL.findall(ben)} vs {CTRL.findall(dzh)}")
        if errs:
            for e in errs[:8]:
                print(" ", e)
            print(f"✗ {name}: {len(errs)} 項錯誤,整批擋下")
            bad += 1
            continue
        for (en, zh) in d:
            if zh and zh != en:
                merged[en] = zh
    with open(out_path, "w", encoding="utf-8") as f:
        for en, zh in merged.items():
            f.write(f"{en}\t{zh}\n")
    print(f"合併 {len(merged)} 則已翻 → {out_path};{bad} 批被擋")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
