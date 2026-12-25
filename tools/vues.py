#!/usr/bin/env python3
"""VICE screenshots without a window: vues.py folder count pause_s [scene] [ntsc]
Runs the demo in warp mode, takes a screenshot every pause_s seconds and reads back a few variables.
scene = 0, 1 or 2: keep only that scene (the others are cut short)."""
import re, socket, subprocess, sys, time
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\w+)", (R / "build/demo.vs").read_text())}
INVITE = re.compile(rb"\(C:\$[0-9a-f]{4}\) $")
def cmd(*lignes):
    s = socket.create_connection(("127.0.0.1", 6510), 5); s.settimeout(0.12)
    tout = b""
    for l in lignes:
        s.sendall(l.encode() + b"\n"); rep, fin = b"", time.time() + 3
        while time.time() < fin:
            try: rep += s.recv(65536)
            except socket.timeout:
                if INVITE.search(rep): break       # prompt, then silence
        tout += rep
    s.sendall(b"x\n"); time.sleep(0.05); s.close()
    return tout.decode("latin1")
def lire(txt):
    ram = {}
    for a, suite in re.findall(r">C:([0-9a-f]{4})  ((?:[0-9a-f]{2} +)+)", txt):
        for i, v in enumerate(suite.split()): ram[int(a, 16) + i] = int(v, 16)
    return ram
if __name__ == "__main__":
    dos, n, pause = Path(sys.argv[1]).resolve(), int(sys.argv[2]), float(sys.argv[3])
    seul = next((int(a) for a in sys.argv[4:] if a.isdigit()), None)
    dos.mkdir(parents=True, exist_ok=True)
    for f in dos.glob("v*.png"): f.unlink()
    v = subprocess.Popen(["x64sc", "-default", "-console", "-warp", "+sound", "-remotemonitor", "-autostartprgmode", "1",
                          *(["-ntsc"] if "ntsc" in sys.argv else []), "-autostart", str(R / "build/superformula.prg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    noms = ["partie", "nfig", "morph", "mbars", "fade", "am", "ak1", "ak2", "ak3", "cadence"]
    try:
        time.sleep(4); i = essais = 0
        while i < n and essais < 12 * n:
            essais += 1
            ram = lire(cmd("m 0002 0060", f"m {sym['partie']:04x} {sym['VARSFIN']:04x}"))
            if seul is not None and (ram.get(sym["partie"]) != seul or ram.get(sym["fade"])):
                if ram.get(sym["partie"]) != seul: cmd(f"> {sym['touche']:04x} 01")
                time.sleep(0.1); continue
            cmd(f'screenshot "{dos}/v{i:02}.png" 2')
            print(i, {x: ram.get(sym[x]) for x in noms}, flush=True)
            i += 1; time.sleep(pause)
    finally:
        try: cmd("quit")
        except OSError: pass
        try: v.wait(3)
        except subprocess.TimeoutExpired: v.kill()
