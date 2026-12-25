// ============================================================================
//  SUPERFORMULA : demo C64 (50 et 60 Hz, 1 MHz). Tout est tire au hasard au demarrage :
//  figures (superformule de J. Gielis), couleurs, ordre des tableaux, musique.
//  Avec l'aide de Claude.
// ============================================================================
//  Carte memoire ($01 = $35 : ROM coupees, E/S visibles)
//   $0801-$3FFF  code, tables, musique
//   $4000 jeu du tunnel   $4800 police   $5000/$5800 jeux dessines (double tampon)
//   $6000 ecran tunnel    $6400 ecran 16x16   $6800 ecran texte   $6C00 sprites
//   $7000-$88FF  tunnel deroule (800 cases)
//   $8900-$9FFF  tables des figures (listes de points, pentes)
//   $A000-$C1FF  remplissage EOR deroule (fabrique au demarrage)
//   $E000-$FEFF  effacement deroule (fabrique au demarrage)
//   $C300-$C9FF  variables     $CFF0 graine conservee d'un lancement a l'autre
.encoding "screencode_upper"
.const CHARP=$4000
.const BUFA=$5000
.const BUFB=$5800
.const SCRP=$6000
.const SCRV=$6400
.const SCRT=$6800
.const SPR=$6c00
.const FILLA=$9fe0
.const FILLB=$b100
.const VIDEA=$e000
.const VIDEB=$ea00
.const GRAINE=$cff0
.const D018P=$80          // ecran $6000, jeu $4000
.const D018I=$82          // ecran $6000, police (intro)
.const D018A=$94
.const D018B=$96
.const D018T=$a2
.const NBARS=16           // duree d'un tableau, en mesures

#import "zp.asm"
.pc = $0801 "BASIC"
:BasicUpstart(debut)
.pc = $0820 "Code"
debut:
        sei
        cld
        ldx #$ff
        txs
        jsr graine_init          // KERNAL et CIA encore en marche
        lda #$7f
        sta $dc0d
        sta $dd0d
        lda $dc0d
        lda $dd0d
        lda #$35
        sta $01
        lda #0
        sta $d011
        sta $d015
        sta $d020
        sta $d021
        sta $d01a
        // variables a zero (la RAM du C64U garde le programme precedent)
        tax
!:      .for (var p=VARS;p<VARSFIN;p+=256) sta p,x
        cpx #ZPFIN
        bcs !s+
        cpx #ZPDEB
        bcc !s+
        sta $00,x
!s:     inx
        bne !-
        lda seed0
        sta rnd
        lda seed0+1
        sta rnd+1
        lda $02a6
        sta norme
        lda $dd00
        and #$fc
        ora #2                   // banque VIC 1
        sta $dd00
        jsr init_tables
        jsr gen_fill             // avant init_ecrans, qui efface les tampons
        jsr init_ecrans
        jsr mus_init
        jsr hex_graine
        jsr irq_init
        lda #$ff
        sta partie               // introduction
        jsr partie_intro
boucle:
        jsr choisir_partie
        lda partie
        bne !+
        jsr partie_tunnel
        jmp boucle
!:      cmp #1
        bne !+
        jsr partie_plein
        jmp boucle
!:      jsr partie_3d
        jmp boucle

#import "hasard.asm"
#import "forme.asm"
#import "ecran.asm"
#import "parties.asm"
#import "musique.asm"
#import "tables.asm"
