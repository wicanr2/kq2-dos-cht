#!/usr/bin/env python3
"""把 <english>\t<utf8中文> 的 TSV 編成 AGS 編譯翻譯檔 .tra。

格式對照 scummvm-src/engines/ags/shared/game/tra_file.cpp(WriteTraData)實作:
  簽名 "AGSTranslation\0"(15 bytes)
  block GameID(id=2): int32 uid + 加密字串(遊戲名)
  block Dict  (id=1): 成對加密字串(原文, 譯文)…以一對空字串結尾
  block TextOpts(id=3): int32 NormalFont / SpeechFont / RightToLeft(-1=不改)
  block ext_sopts(id=0 + 16-byte 名稱 + int64 長度): StringMap(count + 明文字串對)
  EOF: int32 -1
編號 block 外框 = int32 id + int32 內容長度;字串 = int32 長度 + bytes。
加密 = 逐 byte「加上」循環金鑰 "Avis Durgan"(含結尾 null;金鑰 11 字循環)。
"""
import argparse
import struct
import sys

KEY = b"Avis Durgan"


def encrypt(s: bytes) -> bytes:
    buf = s + b"\x00"
    return bytes((b + KEY[i % len(KEY)]) & 0xFF for i, b in enumerate(buf))


def w_str_encrypted(out, s: bytes):
    enc = encrypt(s)
    out += struct.pack("<i", len(enc))
    out += enc
    return out


def w_str_plain(out, s: bytes):
    out += struct.pack("<i", len(s))
    out += s
    return out


def numbered_block(block_id: int, payload: bytes) -> bytes:
    return struct.pack("<i", block_id) + struct.pack("<i", len(payload)) + payload


def string_block(ext_id: bytes, payload: bytes) -> bytes:
    assert len(ext_id) <= 16
    return (struct.pack("<i", 0) + ext_id.ljust(16, b"\x00")
            + struct.pack("<q", len(payload)) + payload)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("tsv", help="輸入 TSV:english<TAB>中文(UTF-8),# 開頭為註解")
    ap.add_argument("-o", "--out", required=True)
    ap.add_argument("--game-uid", type=int, default=0, help="0 = 引擎跳過驗證")
    ap.add_argument("--game-name", default="")
    ap.add_argument("--encoding", default="utf-8")
    ap.add_argument("--normal-font", type=int, default=-1)
    ap.add_argument("--speech-font", type=int, default=-1)
    args = ap.parse_args()

    pairs = []
    with open(args.tsv, encoding="utf-8") as f:
        for ln, line in enumerate(f, 1):
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            cols = line.split("\t")
            if len(cols) < 2 or not cols[0] or not cols[1]:
                print(f"skip line {ln}: 欄位不足", file=sys.stderr)
                continue
            pairs.append((cols[0], cols[1]))

    out = b"AGSTranslation\x00"

    payload = struct.pack("<i", args.game_uid)
    payload = w_str_encrypted(payload, args.game_name.encode("utf-8"))
    out += numbered_block(2, payload)

    payload = b""
    for src, dst in pairs:
        payload = w_str_encrypted(payload, src.encode("utf-8"))
        payload = w_str_encrypted(payload, dst.encode("utf-8"))
    payload = w_str_encrypted(payload, b"")
    payload = w_str_encrypted(payload, b"")
    out += numbered_block(1, payload)

    payload = struct.pack("<iii", args.normal_font, args.speech_font, -1)
    out += numbered_block(3, payload)

    opts = {"encoding": args.encoding}
    payload = struct.pack("<i", len(opts))
    for k, v in opts.items():
        payload = w_str_plain(payload, k.encode("utf-8"))
        payload = w_str_plain(payload, v.encode("utf-8"))
    out += string_block(b"ext_sopts", payload)

    out += struct.pack("<i", -1)

    with open(args.out, "wb") as f:
        f.write(out)
    print(f"寫出 {args.out}:{len(pairs)} 則,{len(out)} bytes")


if __name__ == "__main__":
    main()
