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
.const CLEARA=$e000
.const CLEARB=$ea00
.const SEED=$cff0
.const D018P=$80          // screen $6000, charset $4000
.const D018I=$82          // screen $6000, font (intro)
.const D018A=$94
.const D018B=$96
.const D018T=$a2
.const NBARS=16           // length of a scene, in bars

#import "zp.asm"
.pc = $0801 "BASIC"
:BasicUpstart(start)
.pc = $0820 "Code"
start:
        sei
        cld
        ldx #$ff
        txs
        jsr seed_init            // KERNAL and CIAs still running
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
!:      .for (var p=VARS;p<VARSEND;p+=256) sta p,x
        cpx #ZPEND
        bcs !s+
        cpx #ZPSTART
        bcc !s+
        sta $00,x
!s:     inx
        bne !-
        lda seed0
        sta rnd
        lda seed0+1
        sta rnd+1
        lda $02a6
        sta is_pal
        lda $dd00
        and #$fc
        ora #2                   // VIC bank 1
        sta $dd00
        jsr init_tables
        jsr gen_fill             // before init_screens, which clears the buffers
        jsr init_screens
        jsr mus_init
        jsr seed_hex
        jsr irq_init
        lda #$ff
        sta scene                // introduction
        jsr scene_intro
main_loop:
        jsr choose_scene
        lda scene
        bne !+
        jsr scene_tunnel
        jmp main_loop
!:      cmp #1
        bne !+
        jsr scene_solid
        jmp main_loop
!:      jsr scene_3d
        jmp main_loop

#import "hasard.asm"
#import "forme.asm"
#import "ecran.asm"
#import "parties.asm"
#import "musique.asm"
#import "tables.asm"
