#!/usr/bin/env python3
"""譯文欄半形標點 → 全形(僅當前一字元是 CJK 時),防止中英混排的半形標點。

只動第二欄;第一欄(英文 key)絕不碰。引號內的 parser 指令(純 ASCII 段)因前一字元
非 CJK 而自然不受影響。用法:normalize_punct.py <in.tsv> [<in2.tsv> ...](原地改寫)
"""
import sys
import re

MAP = {',': '，', '!': '！', '?': '？', ';': '；', ':': '：'}
CJK = re.compile(r'[一-鿿　-〿＀-￯]')


def fix(zh: str) -> str:
    out = []
    for i, ch in enumerate(zh):
        if ch in MAP and i > 0 and CJK.match(zh[i - 1]):
            out.append(MAP[ch])
        else:
            out.append(ch)
    return ''.join(out)


def main():
    total = 0
    for path in sys.argv[1:]:
        lines = open(path, encoding='utf-8').read().split('\n')
        changed = 0
        out = []
        for line in lines:
            if '\t' not in line:
                out.append(line)
                continue
            en, zh = line.split('\t', 1)
            nz = fix(zh)
            if nz != zh:
                changed += 1
            out.append(en + '\t' + nz)
        open(path, 'w', encoding='utf-8').write('\n'.join(out))
        print(f'{path}: {changed} 行修正')
        total += changed
    print(f'共 {total} 行')


if __name__ == '__main__':
    main()
