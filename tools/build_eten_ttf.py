#!/usr/bin/env fontforge
# -*- coding: utf-8 -*-
"""把倚天 16×15 點陣字(STDFONT.15/SPCFONT.15/ASCFONT.15)烘成 outline TTF,
給 ScummVM ags(alfont/FreeType)當 agsfnt<N>.ttf 用。

設計:units_per_em = 8(KQ2VGA 全部字型槽 FontInfo.Size=0 → 引擎以 8 渲染),
1 個點陣 pixel = 1 unit → 渲染時 scale = 8px/8upm = 1.0,像素完美。
CJK 佔 16×15(advance 16)、ASCII 8×15(advance 8);ascent 13 / descent 2。
每列水平連續亮點合併成一個矩形 contour。

用法:fontforge -lang=py -script build_eten_ttf.py <out.ttf>
(在 workplace/tools/ 下執行;字模在 tools/assets/eten/)
"""
import sys
import os
import fontforge
import psMat

HERE = os.path.dirname(os.path.abspath(__file__))
ETEN = os.path.join(HERE, "assets", "eten")

W, H = 16, 15
STRIDE = H * 2  # 16 寬 → 2 bytes/列
ASC_STRIDE = 15  # 8 寬 → 1 byte/列
U = 2       # 1 點陣 pixel = U units(em=16、渲染 size 8 → scale 0.5)
# Y_TOP = 字形最上緣在基線上方幾個 pixel。
# [雷] AGS 相容模式(ALFONT_FLG_ASCENDER_EQ_HEIGHT)把 face_ascender 鎖成「名目字級」8,
# alfont 繪字 y 座標 = y + face_ascender - bitmap_top。字形若整個畫在基線上方
# (舊值 13 → bitmap_top=13px),文字就整體上飄 13-8=5px、第一行頂出訊息框。
# 設 8 讓 bitmap_top == face_ascender,字形上緣正好落在請求的 y(上 8px、下 7px)。
Y_TOP = 8


def raw(hi, lo):
    return (hi - 0xA1) * 157 + ((lo - 0x40) if lo < 0x7F else (lo - 0x62))


LAST_SPC = raw(0xA3, 0xBF)
BASE_A440 = raw(0xA4, 0x40)
LAST_COMMON = raw(0xC6, 0x7E)
BASE_C940 = raw(0xC9, 0x40)
N_COMMON = 5401


def eten_slot(hi, lo):
    r = raw(hi, lo)
    if r < 0:
        return None
    if r <= LAST_SPC:
        return ("spc", r)
    if r < BASE_A440:
        return None
    if r <= LAST_COMMON:
        return ("std", r - BASE_A440)
    if r < BASE_C940:
        return None
    return ("std", N_COMMON + (r - BASE_C940))


def rows_of(blob, idx, stride, width):
    g = blob[idx * stride:(idx + 1) * stride]
    if len(g) < stride:
        return None
    rb = (width + 7) // 8
    rows = []
    for y in range(H):
        bits = []
        for x in range(width):
            b = g[y * rb + (x >> 3)]
            bits.append(bool(b & (0x80 >> (x & 7))))
        rows.append(bits)
    return rows


def draw_glyph(glyph, rows, width):
    pen = glyph.glyphPen()
    for y, bits in enumerate(rows):
        x = 0
        top = (Y_TOP - y) * U
        while x < width:
            if bits[x]:
                x0 = x
                while x < width and bits[x]:
                    x += 1
                pen.moveTo((x0 * U, top - U))
                pen.lineTo((x0 * U, top))
                pen.lineTo((x * U, top))
                pen.lineTo((x * U, top - U))
                pen.closePath()
            else:
                x += 1
    pen = None


def main():
    out_path = sys.argv[1]
    std = open(os.path.join(ETEN, "STDFONT.15"), "rb").read()
    spc = open(os.path.join(ETEN, "SPCFONT.15"), "rb").read()
    asc_path = os.path.join(ETEN, "ASCFONT.15")
    asc = open(asc_path, "rb").read() if os.path.exists(asc_path) else None

    f = fontforge.font()
    f.encoding = "UnicodeFull"
    f.em = 16
    f.ascent = 8
    f.descent = 8
    f.fontname = "EtenBitmap15"
    f.familyname = "Eten Bitmap 15"
    f.fullname = "Eten Bitmap 16x15"
    # hhea/OS2 行高:上 8px、下 7px(字高 15,基線穿過中段;超出 em 沒關係,FreeType 照算)
    f.hhea_ascent = Y_TOP * U
    f.hhea_descent = -(H - Y_TOP) * U
    f.hhea_ascent_add = 0
    f.hhea_descent_add = 0
    f.os2_winascent = Y_TOP * U
    f.os2_windescent = (H - Y_TOP) * U
    f.os2_winascent_add = 0
    f.os2_windescent_add = 0
    f.os2_typoascent = Y_TOP * U
    f.os2_typodescent = -(H - Y_TOP) * U
    f.os2_typoascent_add = 0
    f.os2_typodescent_add = 0

    made = 0
    # ASCII 0x20-0x7E
    if asc:
        n_asc = len(asc) // ASC_STRIDE
        for code in range(0x20, 0x7F):
            if code >= n_asc:
                break
            rows = rows_of(asc, code, ASC_STRIDE, 8)
            if rows is None:
                continue
            g = f.createChar(code)
            draw_glyph(g, rows, 8)
            g.width = 8 * U
            made += 1

    # Big5 全域
    n_std = len(std) // STRIDE
    n_spc = len(spc) // STRIDE
    for hi in range(0xA1, 0xFA):
        for lo in list(range(0x40, 0x7F)) + list(range(0xA1, 0xFF)):
            slot = eten_slot(hi, lo)
            if slot is None:
                continue
            kind, idx = slot
            blob, n = (spc, n_spc) if kind == "spc" else (std, n_std)
            if idx >= n:
                continue
            try:
                ch = bytes([hi, lo]).decode("big5")
            except UnicodeDecodeError:
                continue
            cp = ord(ch)
            rows = rows_of(blob, idx, STRIDE, W)
            if rows is None or not any(any(r) for r in rows):
                continue
            g = f.createChar(cp)
            draw_glyph(g, rows, W)
            g.width = 16 * U
            made += 1

    f.generate(out_path)
    print("glyphs:", made, "->", out_path)


if __name__ == "__main__":
    main()
