# Demo_C64 : « SUPERFORMULA »

Démo C64 (50 et 60 Hz, 1 MHz, Kick Assembler) autour de la superformule de Gielis. Tout est tiré au hasard à chaque démarrage :
figures, couleurs, ordre des tableaux, musique. Créée le 2026-12-25. Base commune (hors dépôt) : `../BaseC64/`.

- `make` → `build/superformula.prg` ; `make vice`, `make deploy` (C64 Ultimate), `make d64`.
- `src/demo.asm` : carte mémoire et démarrage ; `zp.asm` page zéro et variables ; `hasard.asm` graine et xorshift ;
  `forme.asm` superformule ; `ecran.asm` IRQ, défilement, sprites, fondus ; `parties.asm` intro, tunnel, formes, 3D ;
  `musique.asm` compositeur et lecteur ; `tables.asm` tables, tunnel déroulé.
- `tools/mesure.py [graine]` (demande `emul6502.py` de Livre_C64, hors dépôt) : cycles par routine et écart avec le calcul flottant (**à relancer si on touche `forme.asm`** ;
  attendu : écart max < 3 sur 125). `tools/vues.py dossier n pause [partie]` : captures VICE. `tools/etat.py` : lit l'état sur le vrai C64.

## Principes
- Superformule en logarithmes (1/256 d'octave), 65 points calculés puis miroir, un point par appel ; fondu entre deux figures
  sur 96 images, lancé en début de mesure paire. m impair impose n3 = n2 (sinon la courbe ne se referme pas).
- Tunnel : 800 cases déroulées (`lda T+angle,x / adc #distance / sta écran`), 50 images/s, écrit devant le faisceau.
- Formes : arêtes XOR dans un jeu 16 x 16 (rayon 54, seules les cases du cercle sont effacées et remplies), deux plans multicolores.
  Pente 8.8 par table des carrés, tracé déroulé sur 4 pixels, points posés sur les pointes et les creux (`lnb`, `klc`/`alc`).
- 3D : 11 x 40 points, faces arrière cachées.
- **Cadence verrouillée à 3 images par dessin** (`echange`) : le temps libre sert à calculer la figure suivante et à repeindre la RAM couleur.
  Budget : ~43 000 cycles par dessin ; m limité à 2..10 pour tenir. `tools/mesure.py` contrôle le tracé et donne le coût par m.
- IRQ : lignes 211 (passage à l'écran texte) et 225 (barres, défilement, sprites, musique). `$01 = $35`, vecteurs en RAM.
- L'IRQ utilise `q1p/q2p`, `it*`, `mt*` : ne pas les prendre dans la boucle principale.
- Ciel : 8 sprites (groupes d'étoiles, 3 vitesses) + 44 étoiles fixes dans les coins libres du jeu 16 x 16 ; pas de sprites dans le tunnel.
  Les 8 boules de la première version ont été **retirées** (jugées bizarres), ne pas les remettre.
- Musique : voix 1 batterie + basse, voix 2 nappe, voix 3 mélodie seule (glissé, vibrato, écho). Première version jugée « trop sèche ».
- Vibrato de la mélodie : ±3-4 cents au plus, après 24 images ; ±13 cents et des échos qui glissent donnaient une mélodie qui tangue.
- Couleurs : 32 palettes (`palA/B/C`), parcourues sans répétition, nouvelle palette à chaque figure (8 palettes gardées 30 s : « souvent les mêmes »).
- Changement de palette par fondu enchaîné (`enchaine`, 4 étapes de 6 images, tables `mel*`). Textes de la démo et **commentaires du code en anglais** (dépôt public) ; étiquettes en français, glossaire dans `demo.asm`.
- **60 Hz détecté au démarrage** (`norme` = `$02A6`, 0 = 60 Hz ; réglages en tête de `gen_fill`) : figures de rayon 48 au lieu de 55, 36 méridiens
  au lieu de 40, 9 branches au plus, un appel de musique sur six sauté, fréquences x 247/256. Le 50 Hz est la version de référence : ne rien lui enlever.
  Essais : `tools/vues.py ... ntsc`, `tools/mesure.py graine ntsc`.
