#!/usr/bin/env python3
"""比對抽字檔與譯文表的 key 集合,抓「內容為 key 被工具鏈改寫」的整類問題。

背景:譯文表是「英文原文 → 中文」的 HashMap,英文原文本身就是執行期查表的 key。
任何一步用 `csv.reader` 讀 TSV(預設 quoting 開啟),以 `"` 開頭的欄位就會被剝掉引號、
句中引號被吃掉、未閉合引號甚至會把 tab 一起吞掉讓整行變形。key 一變形,該句永遠查不中,
實機顯示英文——而且不會有任何錯誤訊息。KQ3 的 AGI 軌曾有 142 句這樣消失(馬那那的命令
幾乎全是引號句),是玩到一半看到英文對白才發現的。

用法:
    verify_key_integrity.py <抽字檔.tsv> <譯文表.tsv> [--runtime <runtime.tsv>]

判定:抽字檔的每一個 key 都必須原封不動出現在譯文表裡。少一個就是 FAIL。
      --runtime 額外檢查已翻譯的 key 是否都進了 runtime 表(Big5 編碼,只收已翻譯者)。

退出碼:0 = 全過,1 = 有 key 遺失/變形。
"""
import argparse
import sys


def raw_pairs(path, encoding="utf-8"):
    """一律 raw split 讀 TSV —— 這支腳本自己絕不能用 csv.reader。"""
    out = []
    with open(path, "rb") as f:
        for line in f.read().split(b"\n"):
            if b"\t" in line:
                k, v = line.split(b"\t", 1)
                out.append((k.decode(encoding, "replace"), v.decode(encoding, "replace")))
    return out


def runtime_keys(path):
    """runtime tsv 的兩欄編碼不同:key 是 latin-1、譯文是 Big5(見 build_cht.py 寫檔段)。
    整行用同一編碼解會誤判(0xFF 開頭的 AGI 廣告看板字串就是這樣被誤報成缺件)。"""
    keys = set()
    with open(path, "rb") as f:
        for line in f.read().split(b"\n"):
            if b"\t" in line:
                keys.add(line.split(b"\t", 1)[0].decode("latin-1"))
    return keys


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("extract", help="抽字檔(引擎 dump 出的原文,唯一真相)")
    ap.add_argument("final", help="譯文表(英文<TAB>中文)")
    ap.add_argument("--runtime", help="部署用 runtime tsv(Big5;只含已翻譯條目)")
    a = ap.parse_args()

    ext = raw_pairs(a.extract)
    fin = dict(raw_pairs(a.final))
    ext_keys = [k for k, _ in ext]

    missing = [k for k in ext_keys if k not in fin]
    quoted = [k for k in ext_keys if k.startswith('"')]
    quoted_missing = [k for k in missing if k.startswith('"')]

    print(f"抽字檔 {len(ext_keys)} 條(以 \" 開頭 {len(quoted)} 條)")
    print(f"譯文表 {len(fin)} 條")

    ok = True
    if missing:
        ok = False
        print(f"\n[FAIL] 譯文表缺 {len(missing)} 個 key"
              f"(其中 {len(quoted_missing)} 個是引號開頭 —— 典型的 csv.reader 剝引號)")
        for k in missing[:20]:
            print(f"    缺: {k[:100]!r}")
        if len(missing) > 20:
            print(f"    …另外 {len(missing) - 20} 個")
    else:
        print(f"\n[PASS] 抽字檔每個 key 都原封不動在譯文表裡")

    if a.runtime:
        run = runtime_keys(a.runtime)
        translated = [k for k in ext_keys if k in fin and fin[k] and fin[k] != k]
        run_missing = [k for k in translated if k not in run]
        if run_missing:
            ok = False
            print(f"\n[FAIL] runtime 表缺 {len(run_missing)} 個已翻譯條目")
            for k in run_missing[:10]:
                print(f"    缺: {k[:100]!r}")
        else:
            print(f"[PASS] {len(translated)} 個已翻譯條目全數進了 runtime 表")

    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
