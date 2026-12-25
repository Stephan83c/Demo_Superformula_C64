#!/usr/bin/env python3
"""Police de la démo (2 Ko) : codes 0-63 = petite police, 64-255 = 48 grandes lettres 16x16 (scale2x), en négatif.
Usage : police.py chargen sortie.bin table.asm"""
import sys
rom = open(sys.argv[1], "rb").read()[:512]
pet = bytearray(rom)
def pose(code, lignes):
    pet[code * 8:code * 8 + 8] = bytes(int(l.replace(".", "0").replace("#", "1"), 2) for l in lignes)
pose(0, ["........"] * 8)
pose(35, ["...##..."] * 7 + ["........"])                                   # '#' -> barre |
pose(38, ["....#...", "....#...", "..####..", ".##.#.#.", ".##.#.#.", "..####..", "....#...", "....#..."])  # '&' -> phi
pose(36, ["...##...", "..####..", ".##..##.", "........", "........", "........", "........", "........"])  # '$' -> ^
GROS = " ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789.,!'-():/+="
assert len(GROS) == 48
def ecran(c): return ord(c) - 64 if c.isalpha() else ord(c)
def pix(code, x, y):
    return bool(0 <= x < 8 and 0 <= y < 8 and rom[code * 8 + y] >> (7 - x) & 1)
sortie, table = bytearray(pet), [64] * 64
for g, c in enumerate(GROS):
    e = ecran(c); table[e] = 64 + 4 * g
    im = [[0] * 16 for _ in range(16)]
    for y in range(8):
        for x in range(8):
            p = pix(e, x, y); h, b, l, r = pix(e, x, y-1), pix(e, x, y+1), pix(e, x-1, y), pix(e, x+1, y)
            q = [p] * 4
            if h != b and l != r:
                q = [l if l == h else p, r if h == r else p, l if l == b else p, r if b == r else p]
            im[2*y][2*x], im[2*y][2*x+1], im[2*y+1][2*x], im[2*y+1][2*x+1] = q
    for cy in (0, 8):
        for cx in (0, 8):
            for y in range(8):
                sortie.append(255 ^ sum(im[cy+y][cx+x] << (7-x) for x in range(8)))
assert len(sortie) == 2048
open(sys.argv[2], "wb").write(sortie)
open(sys.argv[3], "w").write("// genere par tools/police.py\ngrosmap: .byte " + ",".join(map(str, table)) + "\n")
