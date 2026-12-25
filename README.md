# SUPERFORMULA: a Commodore 64 demo

*[Version française](README.fr.md)*

One single equation, millions of shapes. This demo computes Johan Gielis' [superformula](https://en.wikipedia.org/wiki/Superformula)
live on a stock 1 MHz C64. Every start draws a new random seed that picks the shapes, the colours, the order of the scenes and the music:
you never see the same show twice.

| Tunnel | Shapes | Supershape 3D |
|---|---|---|
| ![Tunnel](docs/tunnel.png) | ![Shapes](docs/shapes.png) | ![Supershape 3D](docs/supershape.png) |

## Run it

Download `superformula.prg` or `superformula.d64` from the [latest release](../../releases/latest).

- **C64 / C64 Ultimate**: load the PRG or the disk, then `RUN`.
- **VICE**: `x64sc superformula.prg`
- **SPACE** skips to the next scene.

PAL (50 Hz) and NTSC (60 Hz) are detected at start; tempo and pitch of the music are the same on both. The PAL version was tested on a
C64 Ultimate and in VICE. The final 60 Hz version was tested in VICE only.

## What is inside

- **Superformula in logarithms** on the 6510, within about 3 % of a floating-point reference. The current M, N1, N2, N3 are shown on screen.
- **Tunnel**: full-width character plasma whose rings follow the superformula, at 50/60 frames per second.
- **Shapes**: two nested EOR-filled polygons, about 17 to 20 frames per second.
- **Supershape 3D**: rotating point surface with hidden back faces.
- **Music composed by the seed**: key, chords, bass, arpeggio and melody; drums and bass share one voice, the melody has a single-voice echo.
- 32 palettes with cross-fades between C64 colours, starfield, raster colours in the scroller.

## Build

Needs [Kick Assembler](http://theweb.dk/KickAssembler/) (Java), Python 3, and the C64 character ROM that comes with VICE.

```
make KICKASS=/path/to/KickAss.jar CHARGEN=/path/to/chargen-901225-01.bin
make d64                         # disk image (needs c1541)
make deploy ULTIMATE=<address>   # send to a C64 Ultimate (REST API)
```

Source comments are in English. Label names are in French, with a glossary at the top of `src/demo.asm`.

## Credits

Code and music: Stéphan, with the help of Claude. Superformula: Johan Gielis, 2003. License: [GPL-3.0](LICENSE).
