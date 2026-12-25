#!/usr/bin/env python3
"""VICE screenshots without a window: screenshots.py folder count pause_s [scene] [ntsc]
Runs the demo in warp mode, takes a screenshot every pause_s seconds and reads back a few variables.
scene = 0, 1 or 2: keep only that scene (the others are cut short)."""
import re, socket, subprocess, sys, time
from pathlib import Path
R = Path(__file__).resolve().parent.parent
sym = {m[2]: int(m[1], 16) for m in re.finditer(r"al C:([0-9a-f]+) \.(\w+)", (R / "build/demo.vs").read_text())}
PROMPT = re.compile(rb"\(C:\$[0-9a-f]{4}\) $")
def cmd(*lines):
    s = socket.create_connection(("127.0.0.1", 6510), 5); s.settimeout(0.12)
    output = b""
    for l in lines:
        s.sendall(l.encode() + b"\n"); reply, deadline = b"", time.time() + 3
        while time.time() < deadline:
            try: reply += s.recv(65536)
            except socket.timeout:
                if PROMPT.search(reply): break       # prompt, then silence
        output += reply
    s.sendall(b"x\n"); time.sleep(0.05); s.close()
    return output.decode("latin1")
def parse(txt):
    ram = {}
    for a, rest in re.findall(r">C:([0-9a-f]{4})  ((?:[0-9a-f]{2} +)+)", txt):
        for i, v in enumerate(rest.split()): ram[int(a, 16) + i] = int(v, 16)
    return ram
if __name__ == "__main__":
    folder, n, pause = Path(sys.argv[1]).resolve(), int(sys.argv[2]), float(sys.argv[3])
    only = next((int(a) for a in sys.argv[4:] if a.isdigit()), None)
    folder.mkdir(parents=True, exist_ok=True)
    for f in folder.glob("v*.png"): f.unlink()
    v = subprocess.Popen(["x64sc", "-default", "-console", "-warp", "+sound", "-remotemonitor", "-autostartprgmode", "1",
                          *(["-ntsc"] if "ntsc" in sys.argv else []), "-autostart", str(R / "build/superformula.prg")], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    names = ["scene", "nshape", "morph", "mbars", "fade", "am", "ak1", "ak2", "ak3", "draw_frames"]
    try:
        time.sleep(4); i = tries = 0
        while i < n and tries < 12 * n:
            tries += 1
            ram = parse(cmd("m 0002 0060", f"m {sym['fade']:04x} {sym['VARSEND']:04x}"))
            if only is not None and (ram.get(sym["scene"]) != only or ram.get(sym["fade"])):
                if ram.get(sym["scene"]) != only: cmd(f"> {sym['key']:04x} 01")
                time.sleep(0.1); continue
            cmd(f'screenshot "{folder}/v{i:02}.png" 2')
            print(i, {x: ram.get(sym[x]) for x in names}, flush=True)
            i += 1; time.sleep(pause)
    finally:
        try: cmd("quit")
        except OSError: pass
        try: v.wait(3)
        except subprocess.TimeoutExpired: v.kill()
