# SUPERFORMULA : une démo pour Commodore 64

*[English version](README.md)*

Une seule équation, des millions de formes. Cette démo calcule en direct la [superformule](https://fr.wikipedia.org/wiki/Superformule) de
Johan Gielis sur un C64 d'origine à 1 MHz. À chaque démarrage, une nouvelle graine tire au hasard les figures, les couleurs, l'ordre des
tableaux et la musique : on ne voit jamais deux fois le même spectacle.

| Tunnel | Formes | Supershape 3D |
|---|---|---|
| ![Tunnel](docs/tunnel.png) | ![Formes](docs/shapes.png) | ![Supershape 3D](docs/supershape.png) |

## Lancer la démo

Télécharger `superformula.prg` ou `superformula.d64` dans la [dernière version](../../releases/latest).

- **C64 / C64 Ultimate** : charger le PRG ou la disquette, puis `RUN`.
- **VICE** : `x64sc superformula.prg`
- **ESPACE** passe au tableau suivant.

Le PAL (50 Hz) et le NTSC (60 Hz) sont détectés au démarrage ; la musique garde le même tempo et la même hauteur. La version PAL a été
testée sur un C64 Ultimate et dans VICE. La version 60 Hz finale n'a été testée que dans VICE.

## Ce qu'il y a dedans

- **Superformule en logarithmes** sur le 6510, à environ 3 % près du calcul flottant. Les valeurs M, N1, N2, N3 s'affichent à l'écran.
- **Tunnel** : plasma en caractères sur toute la largeur, dont les anneaux suivent la superformule, à 50/60 images par seconde.
- **Formes** : deux polygones pleins imbriqués (remplissage EOR), environ 17 à 20 images par seconde.
- **Supershape 3D** : surface en points qui tourne, faces arrière cachées.
- **Musique composée par la graine** : tonalité, accords, basse, arpège et mélodie ; batterie et basse partagent une voix, la mélodie a son écho
  sans voix supplémentaire.
- 32 palettes en fondu enchaîné, ciel étoilé, dégradés raster dans le texte défilant.

## Compiler

Il faut [Kick Assembler](http://theweb.dk/KickAssembler/) (Java), Python 3 et la ROM de caractères du C64 fournie avec VICE.

```
make KICKASS=/chemin/KickAss.jar CHARGEN=/chemin/chargen-901225-01.bin
make d64                          # disquette (demande c1541)
make deploy ULTIMATE=<adresse>    # envoi vers un C64 Ultimate (API REST)
```

Les commentaires du code sont en anglais ; les noms d'étiquettes sont en français (glossaire en tête de `src/demo.asm`).

## Crédits

Code et musique : Stéphan, avec l'aide de Claude. Superformule : Johan Gielis, 2003. Licence : [GPL-3.0](LICENSE).
