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
def j(nom, a=0, x=0, y=0):
    ad = sym[nom] if isinstance(nom, str) else nom
    m.ram[0x340:0x349] = bytes([0xA9, a, 0xA2, x, 0xA0, y, 0x4C, ad & 255, ad >> 8])
    return m.appeler(0x340) - 9
def r(n, i=0): return m.ram[sym[n] + i]
def w(n, v, i=0): m.ram[sym[n] + i] = v
graine = int(sys.argv[1], 16) if len(sys.argv) > 1 else 0x1234
NTSC = "ntsc" in sys.argv; w("norme", 0 if NTSC else 1)
w("rnd", graine & 255); w("rnd", graine >> 8, 1); w("sp", sym["t_defile"] & 255); w("sp", sym["t_defile"] >> 8, 1)
j("init_tables"); j("gen_fill"); w("spron", 1)
j("mus_init"); w("mniv", 63)
c = [j("mus_joue") for _ in range(3000)]; print("music avg/max", sum(c) // len(c), max(c))
c = [j("sprites") for _ in range(200)]; print("sky", max(c)); print("scroller", max(j("defile") for _ in range(20)))
tot = pire = essais = 0; nb = 40
for f in range(nb):
    w("etat", 0); cyc = 0
    while r("etat") != 3:
        if r("etat") == 0: essais += 1
        cyc += j("forme_etape")
    tot += cyc
    M, k1, k2, k3 = r("pm"), r("pk1") / 2, r("pk2") / 2, r("pk3") / 2
    v = []
    for k in range(128):
        t = M * k * 2 / 256 * math.pi / 2
        a, b = abs(math.cos(t)), abs(math.sin(t))
        v.append((max(a, 1e-9) ** k2 + max(b, 1e-9) ** k3) ** (-1 / k1))
    mx = max(v); e = max(abs(max(6, 125 * q / mx) - r("rN", k)) for k, q in enumerate(v)); pire = max(pire, e)
    if e > 4: print("error", round(e, 1), M, k1, k2, k3)
print(f"superformula: max error {pire:.2f} out of 125, {nb} shapes, {essais/nb:.1f} tries and {tot//nb} cycles per shape")
for i in range(128): w("rB", r("rN", i), i)
w("morph", 0)
for i in range(128): w("rA", r("rN", i), i); w("rD", 128, i)
print("slice", j("rayons_tranche"))
w("bufhi", 0x50); print("clear", j("vide"), "fill", j("remplit"), "tunnel", j("tunnel"), "table", j("table"))
def contenu(): return bytes(m.ram[0x5000:0x5800])
def attendu(pts, bit):
    """Exact edge crossings of the outline (px, py): same parity rule, in floating point."""
    im = {}
    for (xa, ya), (xb, yb) in zip(pts, pts[1:] + pts[:1]):
        if xa > xb: xa, ya, xb, yb = xb, yb, xa, ya
        for x in range(xa, xb): im.setdefault(x, []).append(ya + (yb - ya) * (x - xa) / (xb - xa))
    return im
pire = 0; tot = []; fautes = 0
for f in range(60):
    w("etat", 0)
    while r("etat") != 3: j("forme_etape")
    for i in range(128): w("rA", r("rN", i), i); w("rD", 128, i)
    w("listn", 255); w("morph", 0); j("charge_liste", r("pm")); c0 = j("rayons_liste")
    cy = j("vide"); assert not any(contenu()), "incomplete clear"
    j("masques", 0, 0x40, 1); cy += j("figure", r("echext") + 7, f * 37 & 255, 1)
    n = r("nlist"); pts = [(r("px", i), r("py", i)) for i in range(n)]
    # compare the edges with the exact outline
    ref = attendu(pts, 1); trace = {}
    for x in range(64):
        ys = [y for y in range(128) if contenu()[(x >> 2) * 128 + y] >> (6 - 2 * (x & 3)) & 1]
        if len(ys) % 2: fautes += 1
        rf = sorted(ref.get(x, []))
        if len(ys) == len(rf) and ys: pire = max(pire, max(abs(a - b) for a, b in zip(ys, rf)))
    j("masques", 0, 0x80, 2); cy += j("figure", r("echint") + 3, f * 91 & 255, r("plist"))
    cy += j("remplit")
    if any(contenu()[c * 128 + y] for c in range(16) for y in (*range(8), *range(121, 128))): fautes += 1
    tot.append((cy, r("pm"), n))
print("shapes: full drawing avg", sum(t[0] for t in tot) // len(tot), "max", max(tot), "; edges: max error %.1f line, %d faults; radii" % (pire, fautes), c0)
par = {}
for c, b, n in tot: par.setdefault(b, []).append(c)
print("  by number of branches (avg/max):", {b: (sum(v) // len(v), max(v)) for b, v in sorted(par.items())})
# 3D: one whole loop, stopped at the call to echange
sauve = m.ram[sym["echange"]:sym["echange"] + 3]
t3 = []
for f in range(20):
    w("etat", 0)
    while r("etat") != 3: j("forme_etape")
    for i in range(128): w("rA", r("rN", i), i); w("rD", 128, i)
    w("rot", f * 13 & 255); w("rot2", f * 29 & 255); w("listn", 255); w("morph", 0)
    j("charge_liste", r("nlist3")); w("rfait", 0); t3.append(j("dessin_3d"))
    if any(contenu()[c * 128 + y] for c in range(16) for y in (*range(8), *range(121, 128))): print("3D: overflow")
print("3D: drawing avg", sum(t3) // len(t3), "max", max(t3))
