#!/usr/bin/env python3
"""Cycles of each routine, and check of the superformula against floating point (uses the 6502 emulator of the
Livre_C64 project, not included here)."""
import math, re, sys
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(R.parent / "Livre_C64/server/livre"))
from emul6502 import Machine
sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\w+)", (R / "build/demo.vs").read_text())}
prg = (R / "build/superformula.prg").read_bytes()
m = Machine(lambda a: True)
m.ram[0x801:0x801 + len(prg) - 2] = prg[2:]
def call(name, a=0, x=0, y=0):
    addr = sym[name] if isinstance(name, str) else name
    m.ram[0x340:0x349] = bytes([0xA9, a, 0xA2, x, 0xA0, y, 0x4C, addr & 255, addr >> 8])
    return m.appeler(0x340) - 9
def peek(n, i=0): return m.ram[sym[n] + i]
def poke(n, v, i=0): m.ram[sym[n] + i] = v
seed = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x1234
NTSC = "ntsc" in sys.argv; poke("is_pal", 0 if NTSC else 1)
poke("rnd", seed & 255); poke("rnd", seed >> 8, 1); poke("sp", sym["t_scroll"] & 255); poke("sp", sym["t_scroll"] >> 8, 1)
call("init_tables"); call("gen_fill"); poke("spron", 1)
call("mus_init"); poke("mlevel", 63)
c = [call("mus_play") for _ in range(3000)]; print("music avg/max", sum(c) // len(c), max(c))
c = [call("sprites") for _ in range(200)]; print("sky", max(c)); print("scroller", max(call("scroller") for _ in range(20)))
total = worst = tries = 0; count = 40
for f in range(count):
    poke("state", 0); cycles = 0
    while peek("state") != 3:
        if peek("state") == 0: tries += 1
        cycles += call("shape_step")
    total += cycles
    M, k1, k2, k3 = peek("pm"), peek("pk1") / 2, peek("pk2") / 2, peek("pk3") / 2
    v = []
    for k in range(128):
        t = M * k * 2 / 256 * math.pi / 2
        a, b = abs(math.cos(t)), abs(math.sin(t))
        v.append((max(a, 1e-9) ** k2 + max(b, 1e-9) ** k3) ** (-1 / k1))
    mx = max(v); e = max(abs(max(6, 125 * q / mx) - peek("rN", k)) for k, q in enumerate(v)); worst = max(worst, e)
    if e > 4: print("error", round(e, 1), M, k1, k2, k3)
print(f"superformula: max error {worst:.2f} out of 125, {count} shapes, {tries/count:.1f} tries and {total//count} cycles per shape")
for i in range(128): poke("rB", peek("rN", i), i)
poke("morph", 0)
for i in range(128): poke("rA", peek("rN", i), i); poke("rD", 128, i)
print("slice", call("slice_radii"))
poke("bufhi", 0x50); print("clear", call("clear_buf"), "fill", call("fill_buf"), "tunnel", call("tunnel"), "update_table", call("update_table"))
def content(): return bytes(m.ram[0x5000:0x5800])
def expected(pts, bit):
    """Exact edge crossings of the outline (px, py): same parity rule, in floating point."""
    im = {}
    for (xa, ya), (xb, yb) in zip(pts, pts[1:] + pts[:1]):
        if xa > xb: xa, ya, xb, yb = xb, yb, xa, ya
        for x in range(xa, xb): im.setdefault(x, []).append(ya + (yb - ya) * (x - xa) / (xb - xa))
    return im
worst = 0; total = []; faults = 0
for f in range(60):
    poke("state", 0)
    while peek("state") != 3: call("shape_step")
    for i in range(128): poke("rA", peek("rN", i), i); poke("rD", 128, i)
    poke("listn", 255); poke("morph", 0); call("load_list", peek("pm")); c0 = call("list_radii")
    cy = call("clear_buf"); assert not any(content()), "incomplete clear"
    call("masks", 0, 0x40, 1); cy += call("draw_shape", peek("scale_out") + 7, f * 37 & 255, 1)
    n = peek("nlist"); pts = [(peek("px", i), peek("py", i)) for i in range(n)]
    # compare the edges with the exact outline
    ref = expected(pts, 1); drawn = {}
    for x in range(64):
        ys = [y for y in range(128) if content()[(x >> 2) * 128 + y] >> (6 - 2 * (x & 3)) & 1]
        if len(ys) % 2: faults += 1
        refs = sorted(ref.get(x, []))
        if len(ys) == len(refs) and ys: worst = max(worst, max(abs(a - b) for a, b in zip(ys, refs)))
    call("masks", 0, 0x80, 2); cy += call("draw_shape", peek("scale_in") + 3, f * 91 & 255, peek("plist"))
    cy += call("fill_buf")
    if any(content()[c * 128 + y] for c in range(16) for y in (*range(8), *range(121, 128))): faults += 1
    total.append((cy, peek("pm"), n))
print("shapes: full drawing avg", sum(t[0] for t in total) // len(total), "max", max(total), "; edges: max error %.1f line, %d faults; radii" % (worst, faults), c0)
per_m = {}
for c, b, n in total: per_m.setdefault(b, []).append(c)
print("  by number of branches (avg/max):", {b: (sum(v) // len(v), max(v)) for b, v in sorted(per_m.items())})
# 3D: one whole loop, stopped at the call to swap
saved = m.ram[sym["swap"]:sym["swap"] + 3]
t3 = []
for f in range(20):
    poke("state", 0)
    while peek("state") != 3: call("shape_step")
    for i in range(128): poke("rA", peek("rN", i), i); poke("rD", 128, i)
    poke("rot", f * 13 & 255); poke("rot2", f * 29 & 255); poke("listn", 255); poke("morph", 0)
    call("load_list", peek("nlist3")); poke("radii_ok", 0); t3.append(call("draw_3d"))
    if any(content()[c * 128 + y] for c in range(16) for y in (*range(8), *range(121, 128))): print("3D: overflow")
print("3D: drawing avg", sum(t3) // len(t3), "max", max(t3))
