//============================================================================
// SUPERFORMULA: C64 demo (50 and 60 Hz, 1 MHz). Everything is drawn at random at start:
// shapes (J. Gielis' superformula), colours, order of the scenes, music.
// Made with the help of Claude.
//============================================================================
// Memory map ($01 = $35: ROMs off, I/O visible)
//  $0801-$3FFF  code, tables, music
//  $4000 tunnel charset  $4800 font     $5000/$5800 drawn charsets (double buffer)
//  $6000 tunnel screen   $6400 16x16 screen  $6800 text screen   $6C00 sprites
//  $7000-$88FF  unrolled tunnel (800 cells)
//  $8900-$9FDF  shape tables (point lists, slopes)
//  $9FE0-$C1FF  unrolled EOR fill (built at start)
//  $E000-$FEFF  unrolled clear (built at start)
//  $C300-$C9FF  variables     $CFF0 seed kept from one run to the next
//  Label names are in French. Glossary:
//   aretes edges      battement beat     ciel sky          couleur colour    defile scroller
//   echange swap      efface/vide clear  forme/figure shape  fondu fade      graine seed
//   hasard randomness image frame        mesure bar        musique music     norme video standard
//   partie scene      plein solid        police font       rayon radius      remplit fill
//   tirer pick        tranche slice      alea random byte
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
.const D018P=$80          // screen $6000, charset $4000
.const D018I=$82          // screen $6000, font (intro)
.const D018A=$94
.const D018B=$96
.const D018T=$a2
.const NBARS=16           // length of a scene, in bars

#import "zp.asm"
.pc = $0801 "BASIC"
:BasicUpstart(debut)
.pc = $0820 "Code"
debut:
        sei
        cld
        ldx #$ff
        txs
        jsr graine_init          // KERNAL and CIAs still running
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
        // clear the variables (the C64U keeps the previous program in RAM)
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
        ora #2                   // VIC bank 1
        sta $dd00
        jsr init_tables
        jsr gen_fill             // before init_ecrans, which clears the buffers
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
