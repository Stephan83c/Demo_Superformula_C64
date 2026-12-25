# Demo_C64: "SUPERFORMULA"

C64 demo (50 and 60 Hz, 1 MHz, Kick Assembler) built around Gielis' superformula. Everything is drawn at random at every start:
shapes, colours, order of the scenes, music. Created on 2026-12-25. Shared knowledge base (not in this repository, in French): `../BaseC64/`.

- `make` → `build/superformula.prg`; `make vice`, `make deploy` (C64 Ultimate), `make d64`.
- `src/demo.asm`: memory map, glossary and startup; `zp.asm` zero page and variables; `hasard.asm` seed and xorshift;
  `forme.asm` superformula; `ecran.asm` IRQs, scroller, sprites, fades; `parties.asm` intro, tunnel, shapes, 3D;
  `musique.asm` composer and player; `tables.asm` tables, unrolled tunnel.
- `tools/mesure.py [seed]` (needs `emul6502.py` from Livre_C64, not in this repository): cycles per routine and error against floating
  point (**run it again after any change to `forme.asm`**; expected: max error < 3 out of 125). `tools/vues.py folder n pause [scene]`:
  VICE screenshots. `tools/etat.py`: reads the state on the real C64.

## Principles
- Superformula in logarithms (1/256 octave), 65 points computed then mirrored, one point per call; morph between two shapes
  over 96 frames, started at the beginning of an even bar. Odd m forces n3 = n2 (otherwise the curve does not close).
- Tunnel: 800 unrolled cells (`lda T+angle,x / adc #distance / sta screen`), 50 frames/s, written ahead of the beam.
- Shapes: XOR edges in a 16 x 16 charset (radius 54, only the cells of the circle are cleared and filled), two multicolour bit planes.
  8.8 slope from the quarter-square table, plotting unrolled over 4 pixels, points placed on the tips and in the hollows (`lnb`, `klc`/`alc`).
- 3D: 11 x 40 points, hidden back faces.
- **Rate locked at 3 frames per drawing** (`echange`): the spare time is used to compute the next shape and repaint colour RAM.
  Budget: ~43,000 cycles per drawing; m is limited to 2..10 to fit. `tools/mesure.py` checks the plotting and gives the cost per m.
- IRQs: lines 211 (switch to the text screen) and 225 (raster bars, scroller, sprites, music). `$01 = $35`, vectors in RAM.
- The IRQ uses `q1p/q2p`, `it*`, `mt*`: do not use them in the main loop.
- Sky: 8 sprites (groups of stars, 3 speeds) + 44 fixed stars in the free corners of the 16 x 16 charset; no sprites in the tunnel.
  The 8 balls of the first version were **removed** (they looked odd): do not bring them back.
- Music: voice 1 drums + bass, voice 2 pad, voice 3 melody alone (glide, vibrato, echo). The first version was judged "too dry".
- Melody vibrato: ±3-4 cents at most, after 24 frames; ±13 cents and gliding echoes made the melody sway.
- Colours: 32 palettes (`palA/B/C`), all shown before any repeats, new palette with every shape (8 palettes kept for 30 s: "often the same ones").
- Palette changes by cross-fade (`enchaine`, 4 steps of 6 frames, `mel*` tables). On-screen texts, source comments and these notes are
  in **English** (public repository); label names in French, glossary in `demo.asm`.
- **60 Hz detected at start** (`norme` = `$02A6`, 0 = 60 Hz; settings at the top of `gen_fill`): shapes of radius 48 instead of 55, 36 meridians
  instead of 40, 9 branches at most, one music call in six skipped, frequencies x 247/256. The 50 Hz version is the reference: take nothing away from it.
  Tests: `tools/vues.py ... ntsc`, `tools/mesure.py seed ntsc`.
