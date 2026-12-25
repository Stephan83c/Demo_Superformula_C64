#!/usr/bin/env python3
"""État de la démo sur le vrai C64 Ultimate, par l'API REST (chaque lecture arrête un instant le processeur)."""
import os, re, sys, time, urllib.request
from pathlib import Path
R = Path(__file__).resolve().parent.parent
_l = R / "local.mk"
IP = os.environ.get("ULTIMATE") or (re.search(r"ULTIMATE\s*=\s*(\S+)", _l.read_text())[1] if _l.exists() else "c64-ultimate.local")
sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\w+)", (R / "build/demo.vs").read_text())}
def mem(a, n=1): return urllib.request.urlopen(f"http://{IP}/v1/machine:readmem?address={a:04X}&length={n}", timeout=5).read()
def texte(a, n): return "".join(chr(c + 64) if 0 < c < 27 else chr(c) if 32 <= c < 64 else " " for c in mem(a, n))
for _ in range(int(sys.argv[1]) if len(sys.argv) > 1 else 5):
    print(texte(0x6800 + 21 * 40, 40), "|", texte(0x6800 + 24 * 40, 40),
          {n: mem(sym[n])[0] for n in ("image", "mbars", "cadence")}, flush=True)
    time.sleep(3)
