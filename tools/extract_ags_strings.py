#!/usr/bin/env python3
"""從 agsutils 反組譯的 .s 檔抽 .strings 段,合併引擎 dump 的資料層文字,產 AGS 翻譯 skeleton。

- .s 的 .strings 段:每行一個帶引號字串(agsutils 轉義:\\' \\" \\\\)。
- 過濾:單一 token(檔名/識別字,無空格無標點)不進 skeleton——它們不會經過顯示層。
- 輸出 TSV:english<TAB>english(待翻欄)。另輸出 sources map 供批次分組。
用法:extract_ags_strings.py <scripts_dir> <datatexts.tsv> <out_skeleton.tsv> <out_sources.tsv>
"""
import glob
import os
import re
import sys


def unescape(s: str) -> str:
    out = []
    i = 0
    while i < len(s):
        if s[i] == '\\' and i + 1 < len(s):
            out.append(s[i + 1])
            i += 2
        else:
            out.append(s[i])
            i += 1
    return ''.join(out)


def parse_strings_section(path):
    strings = []
    in_sec = False
    for line in open(path, encoding='utf-8', errors='replace'):
        line = line.rstrip('\n')
        if line.startswith('.strings'):
            in_sec = True
            continue
        if in_sec:
            if line.startswith('.') or not line.startswith('"'):
                break
            m = re.match(r'^"(.*)"$', line)
            if m:
                strings.append(unescape(m.group(1)))
    return strings


SKIP = re.compile(r'^[A-Za-z0-9_.\-%@&$]+$')  # 單 token:檔名/識別字/巨集


def main():
    scripts_dir, datatexts, out_skel, out_src = sys.argv[1:5]
    seen = {}
    order = []

    def add(text, src):
        if not text or text.isspace():
            return
        if SKIP.match(text):
            return
        if text not in seen:
            seen[text] = set()
            order.append(text)
        seen[text].add(src)

    for path in sorted(glob.glob(os.path.join(scripts_dir, '*.s'))):
        tag = 'script:' + os.path.splitext(os.path.basename(path))[0]
        for s in parse_strings_section(path):
            add(s, tag)

    for line in open(datatexts, encoding='utf-8'):
        line = line.rstrip('\n')
        if '\t' not in line:
            continue
        src, text = line.split('\t', 1)
        add(text, 'data:' + src)

    with open(out_skel, 'w', encoding='utf-8') as f:
        for t in order:
            f.write(f'{t}\t{t}\n')
    with open(out_src, 'w', encoding='utf-8') as f:
        for t in order:
            f.write(f'{t}\t{",".join(sorted(seen[t]))}\n')
    print(f'{len(order)} unique strings -> {out_skel}')


if __name__ == '__main__':
    main()
