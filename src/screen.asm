// ------------------------------------------------------------------ initialisation
init_tables: {
        lda #>SQ
        sta m1+1
        sta m2+1
        sta n1p+1
        sta n2p+1
        sta q1p+1
        sta q2p+1
        sta e1p+1
        sta e2p+1
        ldx #127
!:      lda #60                  // to begin with: a circle
        sta rA,x
        sta rB,x
        sta rcur,x
        lda logr+60
        sta LL,x
        lda #$80
        sta rD,x
        dex
        bpl !-
        rts
}
init_screens: {
        ldx #0
        txa
!:      .for (var p=0;p<4;p++) sta SCRP+p*256,x
        .for (var p=0;p<4;p++) sta SCRV+p*256,x
        .for (var p=0;p<4;p++) sta SCRT+p*256,x
        .for (var p=0;p<4;p++) sta $d800+p*256,x
        inx
        bne !-
        // 16 x 16 grid: code = column*16 + row
        lda #<(SCRV+2*40+12)
        sta cp
        lda #>(SCRV+2*40+12)
        sta cp+1
        ldx #0
!l:     stx t0
        ldy #0
        txa
!c:     sta (cp),y
        clc
        adc #16
        iny
        cpy #16
        bne !c-
        lda cp
        clc
        adc #40
        sta cp
        bcc !+
        inc cp+1
!:      ldx t0
        inx
        cpx #16
        bne !l-
        // text lines
        ldx #39
!:      lda t_hud,x
        sta SCRT+21*40,x
        lda t_bottom,x
        sta SCRT+24*40,x
        lda #64
        sta SCRT+22*40,x
        sta SCRT+23*40,x
        lda #3
        sta $d800+21*40,x
        lda #0
        sta $d800+22*40,x
        sta $d800+23*40,x
        lda #14
        sta $d800+24*40,x
        dex
        bpl !-
        lda #0
        sta $d017
        sta $d01c
        sta $d01d
        jsr clear_buffers
        jsr place_stars
        lda #4
        sta fade
        sta fadeb
        rts
}
clear_buffers: {
        lda #>BUFA
        sta bufhi
        jsr clear_buf
        lda #>BUFB
        sta bufhi
}
// Clear the drawing buffer: only the cells of the circle (radius 55), 2 columns per page (X = 0 and 128).
// Page 0 is only used by column 1, page 7 only by column 14.
clear_buf: lda bufhi
        cmp #>BUFB
        beq clear_b
        lda #0
        ldx #128
        jsr CLEARA
        ldx #0
        jmp (entries+4)
clear_b: lda #0
        ldx #128
        jsr CLEARB
        ldx #0
        jmp (entries+6)
fill_buf: {
        lda bufhi
        cmp #>BUFA
        bne !b+
        ldx #128
        jsr FILLA
        ldx #0
        jmp (entries)
!b:     ldx #128
        jsr FILLB
        ldx #0
        jmp (entries+2)
}
// Build at start the EOR filler (lda #0, then eor adr,x / sta adr,x) and the clearer (sta adr,x) of each buffer
// At 60 Hz (13% less time per frame) the circle is smaller: radius 48 instead of 55.
gen_fill: {
        lda #47
        sta scale_out
        lda #17
        sta scale_in
        lda #39
        sta merid
        lda #0
        sta nlist3
        sta t3
        lda is_pal
        bne !+
        lda #41
        sta scale_out
        lda #15
        sta scale_in
        lda #35
        sta merid
        lda #1
        sta nlist3
        ldx #7
!p:     lda top60,x
        sta top,x
        lda bottom60,x
        sta bottom,x
        dex
        bpl !p-
!:
        lda #<FILLA
        ldy #>FILLA
        ldx #>BUFA
        sec
        jsr build
        lda #<FILLB
        ldy #>FILLB
        ldx #>BUFB
        sec
        jsr build
        lda #<CLEARA
        ldy #>CLEARA
        ldx #>BUFA
        clc
        jsr build
        lda #<CLEARB
        ldy #>CLEARB
        ldx #>BUFB
        clc
build:                           // C = 1: filler
        sta cp
        sty cp+1
        stx t1
        lda #0
        ror
        sta t2
        ldx #0
!page:  cpx #1
        bne !+
        ldy t3                   // entry point of page 1
        lda cp
        sta entries,y
        lda cp+1
        sta entries+1,y
        iny
        iny
        sty t3
!:      cpx #7
        bne !+
        ldy #4                   // before page 7: cpx #128 / bne +1 / rts
!r:     lda page_end,y
        sta (cp),y
        dey
        bpl !r-
        lda cp
        clc
        adc #5
        sta cp
        bcc !+
        inc cp+1
!:      bit t2
        bpl !+
        lda #$a9
        jsr emit
        lda #0
        jsr emit
!:      lda top,x
        sta t0
!l:     bit t2
        bpl !+
        lda #$5d
        jsr emit_addr
!:      lda #$9d
        jsr emit_addr
        inc t0
        lda t0
        cmp bottom,x
        bne !l-
        inc t1
        inx
        cpx #8
        bne !page-
        lda #$60
        bne emit
emit_addr: jsr emit
        lda t0
        jsr emit
        lda t1
emit:   ldy #0
        sta (cp),y
        inc cp
        bne !+
        inc cp+1
!:      rts
page_end: .byte $e0,$80,$d0,$01,$60
top:    .byte 38,19,11,9,9,11,19,38
bottom: .byte 91,110,118,120,120,118,110,91
top60:  .byte 64,28,18,15,15,18,28,64
bottom60: .byte 65,101,111,114,114,111,101,65
}
.const LFILL=2*(53+91+107+111)
.errorif FILLA+LFILL*6+8*2+6 > FILLB, "fillers too long"
.errorif FILLB+LFILL*6+8*2+6 > VARS, "fillers too long"
.errorif CLEARA+LFILL*3+6 > CLEARB, "clearers too long"
.errorif CLEARB+LFILL*3+6 > $fffa, "clearers too long"

// ------------------------------------------------------------------ interrupts
irq_init: {
        lda #<irq_a
        sta $fffe
        lda #>irq_a
        sta $ffff
        lda #<no_irq
        sta $fffa
        sta $fffc
        lda #>no_irq
        sta $fffb
        sta $fffd
        lda #$08
        sta next16
        lda #D018I
        sta next18
        lda #0
        sta tex
        lda #<t_scroll
        sta sp
        lda #>t_scroll
        sta sp+1
        lda #211
        sta $d012
        lda #$1b
        sta $d011
        lda #1
        sta $d01a
        sta $d019
        cli
        rts
}
no_irq: rti

// Line 211: row 20 is empty, switch to the text screen there
irq_a:  pha
        txa
        pha
        tya
        pha
        lda #0
        ldx #212
!:      cpx $d012
        bne !-
        .fill 23, NOP            // write in the border: changing $D018 mid-line leaves a stray pixel
        sta $d021
        lda #D018T
        sta $d018
        lda #$08
        sta $d016
        lda #$1b
        sta $d011
        lda #225
        sta $d012
        lda #<irq_b
        sta $fffe
        lda #>irq_b
        sta $ffff
        lda #1
        sta $d019
        pla
        tay
        pla
        tax
        pla
        rti

// Line 225: raster bars in the scroller letters, then set-up of the next frame, sprites, music
irq_b:  pha
        txa
        pha
        tya
        pha
        cld
        lda frame
        lsr
        and #31
        tay
        ldx #226
        // During line N, the colour of line N+1 is written in the border (cycles 57-63): the 7 cycles
        // of jitter of the wait stay invisible. Lines 227 and 235: badlines, the VIC does the waiting.
        .for (var n=226;n<=242;n++) {
!w:             cpx $d012
                bne !w-
                .if (n==226) {
                        lda xs   // 38 columns + fine scroll (empty line of the small font)
                        sta $d016
                        .fill 17, NOP
                        lda bars,y
                } else .if (n==242) {
                        lda #$08
                        sta $d016
                        .fill 18, NOP
                        lda #0
                        nop
                } else {
                        lda bars,y
                        .if (n!=227 && n!=235) .fill 20, NOP
                }
                .if (n!=242) iny
                inx
                sta $d021
        }
        jsr scroller
        lda beat
        beq !+
        dec beat
!:      lda is_pal               // 0 = 60 Hz: one call in six is skipped, same tempo
        bne !+
        dec nt
        bpl !+
        lda #5
        sta nt
        bne !s+
!:      jsr mus_play
!s:     // set-up of the next frame, once line 250 has passed (or already at the top of the next frame)
!:      bit $d011
        bmi !+
        lda $d012
        cmp #243
        bcc !+
        cmp #251
        bcc !-
!:      lda next18
        sta $d018
        lda next16
        sta $d016
        lda color0
        sta $d021
        lda color1
        sta $d022
        lda color2
        sta $d023
        lda #211
        sta $d012
        lda #<irq_a
        sta $fffe
        lda #>irq_a
        sta $ffff
        lda #1
        sta $d019
        inc frame
        jsr sprites
        lda #$7f                 // space bar
        sta $dc00
        lda $dc01
        and #$10
        bne !+
        lda key
        bne !k+
        lda #1
        sta key
        bne !k+
!:      lda #0
        ldx key
        cpx #2
        bne !k+
        sta key
!k:     pla
        tay
        pla
        tax
        pla
        rti

// ------------------------------------------------------------------ scroller (2 rows)
scroller: {
        lda xs
        sec
        sbc #2
        bcc !+
        sta xs
        rts
!:      lda #6
        sta xs
        ldx #0
!:      lda SCRT+22*40+1,x
        sta SCRT+22*40,x
        lda SCRT+23*40+1,x
        sta SCRT+23*40,x
        inx
        cpx #39
        bne !-
        lda half_char
        beq !new_char+
        ldy char_code: #0
        iny
        lda #0
        sta half_char
        beq !store+
!new_char: ldy #0
        lda (sp),y
        cmp #$ff
        bne !+
        lda #<t_scroll
        sta sp
        lda #>t_scroll
        sta sp+1
        lda (sp),y
!:      inc sp
        bne !+
        inc sp+1
!:      tax
        ldy bigmap,x
        sty char_code
        inc half_char
!store: sty SCRT+22*40+39
        iny
        iny
        sty SCRT+23*40+39
        rts
}

// ------------------------------------------------------------------ sky: 8 small groups of stars as sprites,
// one 20-line band each, three speeds (parallax), behind the shapes; fixed stars that twinkle.
.const NSTARS=44
sprites: {
        lda spron
        beq !+
        lda fade                 // the sky fades out with the scene
        beq !on+
        lda #0
!:      sta $d015
        rts
!on:    lda sky                  // 4 sprites per frame, taking turns
        eor #1
        sta sky
        ora #6
        tax
!b:     lda sprf,x
        clc
        adc star_speed,x
        sta sprf,x
        lda sprx,x
        adc #0
        cmp #174                 // 348 pixels: off the right edge
        bcc !+
        lda #0
!:      sta sprx,x
        asl
        sta it0
        lda it1                  // bit 8
        ora sprite_bit,x
        bcs !+
        eor sprite_bit,x
!:      sta it1
        lda sprf,x
        asl                      // half pixel
        lda it0
        adc #0
        sta it0
        txa
        asl
        tay
        lda it0
        sta $d000,y
        dex
        dex
        bpl !b-
        lda it1
        sta $d010
        lda #$ff
        sta $d015
        // one fixed star changes brightness on every frame
        ldx twinkle: #0
        dex
        bpl !+
        ldx #NSTARS-1
!:      stx twinkle
        txa
        clc
        adc frame
        lsr
        and #7
        tay
        lda glow,y
        ldy mode3d
        bne !+
        ora #8
!:      ldy star_lo,x
        sty !a+ +1
        ldy star_hi,x
        sty !a+ +2
!a:     sta $d800
        rts
}
star_speed: .byte 60,180,100,240,60,140,220,80
sprite_bit: .byte 1,2,4,8,16,32,64,128
glow:   .byte 6,6,4,3,1,3,4,6
// outside the 16 x 16 grid (columns 12 to 27)
.var star_pos = List()
.for (var i=0;i<NSTARS;i++) {
  .var c = mod(i*7+floor(i/3)*5,24)
  .eval star_pos.add((c<12 ? c : c+16) + 40*mod(i*11+3,20))
}
star_lo: .fill NSTARS, <($d800+star_pos.get(i))
star_hi: .fill NSTARS, >($d800+star_pos.get(i))
// Put the fixed stars on the 16 x 16 screen: codes 1, 17, 14, 30 of the drawn charset, corners the shapes never touch
place_stars: {
        ldx #NSTARS-1
!:      lda star_lo,x
        sta cp
        lda star_hi,x
        sec
        sbc #>($d800-SCRV)
        sta cp+1
        txa
        and #3
        tay
        lda star_code,y
        ldy #0
        sta (cp),y
        dex
        bpl !-
        lda #$0c
        sta BUFA+1*8+2
        sta BUFB+1*8+2
        lda #$c0
        sta BUFA+17*8+5
        sta BUFB+17*8+5
        lda #$30
        sta BUFA+14*8+3
        sta BUFB+14*8+3
        lda #$03
        sta BUFA+30*8+6
        sta BUFB+30*8+6
        // sprites
        ldx #7
!:      txa
        and #3
        ora #$b0
        sta SCRP+$3f8,x
        sta SCRV+$3f8,x
        sta SCRT+$3f8,x
        lda star_color,x
        sta $d027,x
        lda star_start,x
        sta sprx,x
        txa
        asl
        tay
        lda star_y,x
        sta $d001,y
        dex
        bpl !-
        lda #$ff
        sta $d01b                // behind the shapes
        rts
star_code: .byte 1,17,14,30
star_color: .byte 11,14,12,1,6,12,15,11
star_start: .byte 20,130,75,160,45,100,10,145
star_y: .fill 8, 51+i*19
}

// ------------------------------------------------------------------ colours and fades
// pal -> pal_faded (darkened fade times) -> registers
set_colors: {
        ldx #3
!c:     lda pal,x
        ldy fade
        beq !f+
!:      sty t0
        tay
        lda darker,y
        ldy t0
        dey
        bne !-
!f:     sta pal_faded,x
        dex
        bpl !c-
        lda pal_faded
        sta color0
        ldx pal_faded+1
        ldy pal_faded+2
        lda scene
        cmp #1
        bne !+
        ldx pal_faded+2          // solid shapes: the bright shade goes to the large shape
        ldy pal_faded+1
!:      stx color1
        sty color2
        rts
}
// repaint row X (0-19) of colour RAM; X preserved
paint_row: {
        stx t0
        lda row40,x
        sta cp
        cpx #7
        lda #$d8
        bcc !+
        lda #$d9
        cpx #13
        bcc !+
        lda #$da
!:      sta cp+1
        lda mode3d
        beq !mc+
        ldy row_color,x
        lda pal_faded,y
        jmp !row+
!mc:    lda pal_faded+3
        ora #8
!row:   ldy #39
!:      sta (cp),y
        dey
        bpl !-
        ldx t0
        rts
}
apply_colors: {
        jsr set_colors
        ldx #19
!:      jsr paint_row
        dex
        bpl !-
        lda #0
        sta rows_left
        rts
}
// Cross-fade from one palette to another: 4 steps of 6 frames. Colour RAM is repainted 4 rows at a time
// so that the frame rate holds.
crossfade: {
        lda rows_left
        beq !step+
        lda scene                // shapes and 3D: repainted by swap, in the spare time
        bne !done+
paint:  ldy #4
        sty t1
!r:     ldx rows_left
        dex
        jsr paint_row
        stx rows_left
        txa
        beq !done+
        dec t1
        bne !r-
!done:  rts
!step:  lda trans
        beq !done-
        lda frame
        sec
        sbc transt
        cmp #6
        bcc !done-
        lda frame
        sta transt
        ldx #6
!c:     lda pal_from,x
        asl
        asl
        asl
        asl
        ora pal_to,x
        tay
        lda trans
        cmp #4
        beq !target+
        cpx #3
        beq !mc+
        cmp #2
        bcc !one+
        beq !two+
        lda mix3,y
        jmp !set+
!one:   lda mix1,y
        jmp !set+
!two:   lda mix2,y
        jmp !set+
!mc:    cmp #2
        bcc !one+
        beq !two+
        lda mix3m,y
        jmp !set+
!one:   lda mix1m,y
        jmp !set+
!two:   lda mix2m,y
        jmp !set+
!target: lda pal_to,x
!set:   sta pal,x
        dex
        bpl !c-
        inc trans
        lda trans
        cmp #5
        bne !+
        lda #0
        sta trans
!:      jsr set_colors
        lda #20
        sta rows_left
        jmp make_bars
}
row_color: .byte 1,1,1,1,1,2,2,3,3,3,3,3,3,2,2,1,1,1,1,1

// one fade step every 5 frames at most
fade_step: {
        lda fade
        cmp fadeb
        beq !done+
        lda frame
        sec
        sbc fadet
        cmp #5
        bcc !done+
        lda frame
        sta fadet
        lda fade
        cmp fadeb
        bcc !up+
        dec fade
        jmp apply_colors
!up:    inc fade
        jmp apply_colors
!done:  rts
}

// Next palette: odd step drawn at start, so all 32 palettes are shown before any comes back.
// palette_now: at once; palette_smooth: through the cross-fade.
palette_now: {
        jsr pick_palette
        ldx #6
!:      lda pal_to,x
        sta pal,x
        dex
        bpl !-
        lda #0
        sta trans
        sta rows_left
        jmp make_bars
}
palette_smooth: {
        ldx #6
!:      lda pal,x
        sta pal_from,x
        dex
        bpl !-
        lda #1
        sta trans
        lda frame
        sta transt
}
pick_palette: {
        lda pal_step
        bne !+
        jsr rand
        sta palnum
        jsr rand
        and #$0e
        ora #$09                 // 9, 11, 13 or 15
        sta pal_step
!:      clc
        adc palnum
        and #31
        sta palnum
        tax
        lda #0
        sta pal_to
        lda palA,x
        sta pal_to+1
        lda palB,x
        sta pal_to+2
        lda palC,x
        sta pal_to+3
        txa                      // scroller bars: another palette
        eor #21
        tax
        lda palA,x
        sta pal_to+4
        lda palB,x
        sta pal_to+5
        lda palC,x
        sta pal_to+6
        rts
}
// symmetric gradient over 16 lines, 4 times
make_bars: {
        lda pal+4
        ldy #0
        jsr band
        lda pal+5
        ldy #2
        jsr band
        lda pal+6
        ldy #4
        jsr band
        lda #1
        ldy #6
        jsr band
        ldx #0
!:      lda bars,x
        sta bars+16,x
        sta bars+32,x
        sta bars+48,x
        inx
        cpx #16
        bne !-
        rts
band:   sta bars,y
        sta bars+1,y
        pha
        tya
        eor #14                  // symmetric: 14-y
        tay
        pla
        sta bars,y
        sta bars+1,y
        rts
}

// ------------------------------------------------------------------ display: parameters of the shape
update_hud: {
        lda hud
        bne !+
        rts
!:      lda #0
        sta hud
        lda am
        ldx #2
        jsr two_digits
        lda ak1
        ldx #9
        jsr half
        lda ak2
        ldx #19
        jsr half
        lda ak3
        ldx #29
        jsr half
        lda nshape
        ldx #0
!c:     cmp #100
        bcc !+
        sbc #100
        inx
        bne !c-
!:      pha
        txa
        ora #$30
        sta SCRT+24*40+20
        pla
        ldy #$2f
        sec
!:      iny
        sbc #10
        bcs !-
        adc #$3a
        sta SCRT+24*40+22
        tya
        sta SCRT+24*40+21
        rts
half:   pha
        lsr
        jsr two_digits
        pla
        lsr
        lda #$30
        bcc !+
        lda #$35
!:      sta SCRT+21*40+3,x
        rts
two_digits: ldy #$2f
        sec
!:      iny
        sbc #10
        bcs !-
        adc #$3a
        sta SCRT+21*40+1,x
        tya
        sta SCRT+21*40,x
        rts
}
seed_hex: {
        lda SEED+1
        ldx #0
        jsr hex_byte
        lda SEED
        ldx #2
hex_byte: pha
        lsr
        lsr
        lsr
        lsr
        jsr !h+
        inx
        pla
        and #15
!h:     cmp #10
        bcc !+
        sbc #9                   // A = 1
        bne !p+
!:      ora #$30
!p:     sta SCRT+24*40+5,x
        rts
}
// scene name (X = 0, 14, 28)
scene_name: {
        ldy #0
!:      lda t_names,x
        sta SCRT+24*40+26,y
        inx
        iny
        cpy #14
        bne !-
        rts
}
//            0         1         2         3
//            0123456789012345678901234567890123456789
t_hud:  .text "M=00  N1=00.0   N2=00.0   N3=00.0       "
.errorif t_hud+40 != *, "hud"
t_bottom: .text "SEED 0000     SHAPE 000                 "
.errorif t_bottom+40 != *, "bottom"
t_names: .text "        TUNNEL        SHAPES SUPERSHAPE 3D"
.errorif t_names+42 != *, "names"
t_scroll:
        .text "      SUPERFORMULA !   ONE SINGLE EQUATION, MILLIONS OF SHAPES...   "
        .text "STARS, FLOWERS, CRYSTALS, SEASHELLS: EVERYTHING IS COMPUTED LIVE BY THE 6510 AT 1 MHZ.   "
        .text "EVERY TIME YOU START THE DEMO, A NEW SEED PICKS THE SHAPES, THE COLOURS, THE ORDER OF THE SCENES AND EVEN THE MUSIC: "
        .text "YOU WILL NEVER SEE THE SAME SHOW TWICE.   "
        .text "SUPERFORMULA BY JOHAN GIELIS, 2003.   PRESS SPACE FOR THE NEXT SCENE.   "
        .text "CODE AND MUSIC: STEPHAN, WITH THE HELP OF CLAUDE.   CHRISTMAS 2026.   GREETINGS TO ALL C64 FANS !          "
        .byte $ff
