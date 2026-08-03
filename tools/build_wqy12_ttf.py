#!/usr/bin/env fontforge
# -*- coding: utf-8 -*-
"""把文泉驛點陣宋 12px(wenquanyi_9pt.pcf → BDF)烘成 outline TTF,
給 ScummVM ags(alfont/FreeType)當 agsfnt<N>.ttf 用。

為什麼從倚天 16×15 換成 12px:KQ2VGA 是 320×200 原生解析度、英文字型名目 8px,
16px 中文一行只塞 17 字、長旁白(開場 6 行)直接撐爆訊息框;12px 一行 23 字、
行高 12,同樣訊息少 1–2 行,framed message 塞得下(2026-08-03 實機對照定案)。
授權:WenQuanYi Bitmap Song = GPLv2 + font embedding exception,可隨包散布。

幾何(對齊 alfont 的 AGS 相容模式,見 build_eten_ttf.py 的 [雷] 註解):
  em=24、渲染 size 8 → scale 1/3,1 點陣 pixel = 3 units,像素完美。
  ALFONT_FLG_ASCENDER_EQ_HEIGHT 鎖 face_ascender=8 → 字形上緣必須 ≤ 基線上方 8px。
  WQY 字形主體 top=10/bottom=-1(實測分布),整體下移 SHIFT=2 → 上 8、下 3。

用法:fontforge -lang=py -script build_wqy12_ttf.py <wqy12.bdf> <out.ttf>
(BDF 由 xfonts-wqy 的 wenquanyi_9pt.pcf 經 pcf2bdf 轉出,見 BUILD.md)
"""
import sys
import fontforge

U = 3        # 1 點陣 pixel = 3 units(em=24、渲染 size 8 → scale 1/3)
SHIFT = 2    # 全字形下移 2px:主體 top 10→8,對齊 face_ascender=8
ASC_PX = 8   # 下移後上緣
DESC_PX = 4  # 下移後下緣(bottom -1→-3,少數 -2→-4)

# [雷] alfont 的 VExtent(→行距)取 font-wide bbox:BDF 全字集裡非中文區
# (西里爾、箭頭…)有更高的字形,不濾掉會把行距從 12 撐到 19。
# 只收會用到的碼位範圍,並把超出 [-DESC_PX, ASC_PX) 的像素列硬裁掉。
RANGES = [
    (0x0020, 0x007E),   # ASCII
    (0x2018, 0x201D),   # 彎引號
    (0x2026, 0x2026),   # …
    (0x3000, 0x301F),   # CJK 標點(、。「」『』…)
    (0x4E00, 0x9FFF),   # CJK 統一漢字
    (0xFE30, 0xFE4F),   # 直排標點(保險)
    (0xFF01, 0xFF65),   # 全形英數標點
]


def wanted(cp):
    return any(a <= cp <= b for a, b in RANGES)


def parse_bdf(path):
    glyphs = {}
    enc = None
    dw = 0
    bbx = None
    rows = None
    in_bitmap = False
    for line in open(path, encoding="latin1"):
        line = line.rstrip()
        if line.startswith("ENCODING"):
            enc = int(line.split()[1])
        elif line.startswith("DWIDTH"):
            dw = int(line.split()[1])
        elif line.startswith("BBX"):
            _, w, h, xo, yo = line.split()
            bbx = (int(w), int(h), int(xo), int(yo))
        elif line == "BITMAP":
            in_bitmap = True
            rows = []
        elif line == "ENDCHAR":
            if enc is not None and enc >= 0x20 and bbx:
                glyphs[enc] = (dw, bbx, rows)
            enc, dw, bbx, rows, in_bitmap = None, 0, None, None, False
        elif in_bitmap:
            rows.append(line)
    return glyphs


def draw_glyph(g, dw, bbx, hexrows):
    w, h, xo, yo = bbx
    pen = g.glyphPen()
    for r, hx in enumerate(hexrows):
        bits = int(hx, 16)
        nbits = len(hx) * 4
        y_px = (yo + h - 1 - r) - SHIFT       # 該列 pixel 的下緣(基線相對)
        if y_px >= ASC_PX or y_px < -DESC_PX:
            continue                          # 硬裁超界像素列,守住 VExtent
        top = (y_px + 1) * U
        x = 0
        while x < w:
            if bits & (1 << (nbits - 1 - (x + 0))):
                x0 = x
                while x < w and (bits & (1 << (nbits - 1 - x))):
                    x += 1
                pen.moveTo(((xo + x0) * U, top - U))
                pen.lineTo(((xo + x0) * U, top))
                pen.lineTo(((xo + x) * U, top))
                pen.lineTo(((xo + x) * U, top - U))
                pen.closePath()
            else:
                x += 1
    pen = None
    g.width = dw * U


def main():
    bdf_path, out_path = sys.argv[1], sys.argv[2]
    glyphs = parse_bdf(bdf_path)

    f = fontforge.font()
    f.encoding = "UnicodeFull"
    # [雷] fontforge 的 em = ascent + descent(先設 f.em 再改 ascent 會把 em 重算掉,
    # 上一版因此烘出 unitsPerEm=29 → 渲染非整數縮放、筆畫破損)。兩者顯式加總 = 24。
    f.ascent = 12
    f.descent = 12
    f.fontname = "WQYBitmap12"
    f.familyname = "WenQuanYi Bitmap 12"
    f.fullname = "WenQuanYi Bitmap Song 12px (rebaselined)"
    f.copyright = "WenQuanYi Bitmap Song, GPLv2 with font embedding exception"
    f.hhea_ascent = ASC_PX * U
    f.hhea_descent = -DESC_PX * U
    f.hhea_ascent_add = 0
    f.hhea_descent_add = 0
    f.os2_winascent = ASC_PX * U
    f.os2_windescent = DESC_PX * U
    f.os2_winascent_add = 0
    f.os2_windescent_add = 0
    f.os2_typoascent = ASC_PX * U
    f.os2_typodescent = -DESC_PX * U
    f.os2_typoascent_add = 0
    f.os2_typodescent_add = 0

    made = 0
    for cp, (dw, bbx, rows) in glyphs.items():
        if not wanted(cp):
            continue
        if not rows or not any(int(r, 16) for r in rows):
            if cp != 0x20:
                continue
        g = f.createChar(cp)
        draw_glyph(g, dw, bbx, rows)
        made += 1
    # 空白字元保底
    if 0x20 not in glyphs:
        g = f.createChar(0x20)
        g.width = 6 * U

    f.generate(out_path)
    print("glyphs:", made, "->", out_path)


if __name__ == "__main__":
    main()
