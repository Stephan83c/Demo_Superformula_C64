// ------------------------------------------------------------------ scene sequencing
choose_scene: {
!:      lda #3
        jsr rand_mod
        cmp scene
        beq !-
        sta scene
        rts
}
// common to all scenes
scene_start: {
        jsr palette_now
        lda #0
        sta fadeb
        sta done
        lda #4
        sta fade
        jsr apply_colors
        lda frame
        sta seen
        sta drawn_at
        sta fadet
        lda #$ff
        sta listn
        lda mbars
        sta bar0
        rts
}
// C = 1 when the fade-out is over
scene_next: {
        jsr update_hud
        jsr fade_step
        jsr crossfade
        lda done
        bne !leave+
        lda key
        cmp #1
        bne !+
        lda #2
        sta key
        jsr rand                 // the moment of the key press also stirs the random generator
        lda rnd
        eor $dc04
        sta rnd
        jmp !go+
!:      lda mbars
        sec
        sbc bar0
        cmp #NBARS
        bcc !no+
!go:    lda #1
        sta done
        lda #4
        sta fadeb
!no:    clc
        rts
!leave: lda fade
        cmp #4
        bne !no-
        jsr wait_frame           // the black colours are on screen
        jsr wait_frame
        sec
        rts
}
wait_frame: {
        lda frame
!:      cmp frame
        beq !-
        rts
}

// ------------------------------------------------------------------ 0: introduction
scene_intro: {
        lda #1                   // plain background, light text
        sta mode3d
        lda #4+8                 // pad and melody
        sta mlevel
        jsr scene_start
        lda #0
        sta pal
        lda #<t_intro
        sta m1                   // temporary read pointer
        lda #>t_intro
        sta m1+1
!next_line: jsr full_shape
        // one letter per frame
        ldy #0
        lda (m1),y
        cmp #$ff
        beq !wait+
        sta t3                   // row
        inc m1
        bne !+
        inc m1+1
!:      ldx t3
        lda row40,x
        sta tp
        lda #>SCRP
        cpx #7
        bcc !+
        lda #(>SCRP)+1
        cpx #13
        bcc !+
        lda #(>SCRP)+2
!:      sta tp+1
        lda #0
        sta npt
!letter: ldy #0
        lda (m1),y
        inc m1
        bne !+
        inc m1+1
!:      cmp #$fe
        beq !next_line-
        ldy npt
        sta (tp),y
        inc npt
        lda #$20
        cmp (tp),y
        beq !+
        jsr wait_frame
!:      jsr fade_step
        jmp !letter-
!wait:
        lda #>SQ
        sta m1+1
        lda #0
        sta tex
wave_loop: jsr wait_frame
        // colour wave over the letters
        inc tex
        lda tex
        and #3
        bne !+
        jsr wave
!:      lda tex
        cmp #60
        bne !+
        lda #1
        sta spron
!:      jsr scene_next
        bcs !done+
        jsr shape_morph
        jsr slice_radii
        lda mbars
        cmp #6
        bcc wave_loop
        lda done
        bne wave_loop
        inc done
        lda #4
        sta fadeb
        bne wave_loop
!done:  rts
wave:   lda tex
        lsr
        lsr
        tax
        ldy #0
!:      txa
        and #15
        stx t0
        tax
        lda gradient,x
        .for (var r=0;r<20;r+=1) .if (r==3||r==8||r==10||r==12||r==15) sta $d800+r*40,y
        ldx t0
        inx
        iny
        cpy #40
        bne !-
        rts
}
gradient: .byte 6,6,4,14,3,13,1,1,1,1,7,10,8,2,9,6
t_intro:
        .byte 3
        .text "       S U P E R F O R M U L A"
        .byte $fe,8
        .text "   R(&) = ( #COS(M&/4)/A#$N2"
        .byte $fe,10
        .text "          + #SIN(M&/4)/B#$N3 )$(-1/N1)"
        .byte $fe,12
        .text "    M, N1, N2, N3: RANDOM EVERY TIME"
        .byte $fe,15
        .text "         J. GIELIS, 2003"
        .byte $fe,$ff

// ------------------------------------------------------------------ 1: full-screen tunnel, one drawing per frame
scene_tunnel: {
        lda #0
        sta mode3d
        sta spron
        lda #1+2+4+8+32
        sta mlevel
        ldx #0
        jsr scene_name
        jsr scene_start
        jsr rand                 // random speed and direction
        and #3
        tax
        lda time_speeds,x
        sta vtime
        jsr rand
        and #3
        tax
        lda rot_speeds,x
        sta vrot
        ldx #0                   // first drawing before switching the screen on
        jsr update_table
        ldx #0
        jsr tunnel
        lda #D018P
        sta next18
        lda #$18
        sta next16
        lda frame
        sta tun_seen
!loop:
!:      lda frame                // frame already gone: carry on, a small delay is caught up
        cmp tun_seen
        beq !-
        sta tun_seen
        jsr elapsed
        lda rot
        lsr
        tax
        jsr tunnel               // starts right after IRQ B and stays ahead of the beam: no tearing
        jsr update_table         // for the next frame
        jsr shape_morph
        jsr slice_radii
        lda fade
        cmp fadeb
        bne !next+
        lda rows_left            // time taken by the colours
        bne !next+
!:      lda $d012                // spare time: next shape
        cmp #90
        bcc !next+
        cmp #195
        bcs !next+
        bit $d011
        bmi !next+
        lda state
        cmp #3
        beq !next+
        jsr shape_step
        jmp !-
!next:
        lda beat                 // the tunnel speeds up on the bass drum
        lsr
        ldx vtime
        bpl !+
        eor #$ff
        sec
!:      adc vtime
        clc
        adc time
        sta time
        lda rot
        clc
        adc vrot
        sta rot
        jsr scene_next
        bcc !loop-
        lda #0
        sta spron
        rts
time_speeds: .byte 1,2,$fe,$ff
rot_speeds: .byte 1,$ff,2,$fe
}

// ------------------------------------------------------------------ 2: two nested solid shapes
// Show the drawn buffer at a fixed rate: 3 frames per drawing. The time left is used to compute the
// next shape (at least one step every 4 drawings).
.const DRAW_FRAMES=3
swap: {
        ldx #D018A
        lda bufhi
        cmp #>BUFA
        beq !+
        ldx #D018B
!:      stx next18
        eor #>(BUFA^BUFB)
        sta bufhi
        lda frame
        sta cs
        inc force
        lda force
        and #3
        beq !compute+
idle_loop: lda frame             // has the IRQ picked up the new buffer?
        cmp cs
        beq !compute+
        sec
        sbc drawn_at
        cmp #DRAW_FRAMES
        bcs !next+
!compute: lda rows_left
        beq !+
        jsr crossfade.paint
        jmp idle_loop
!:      jsr shape_step
        jmp idle_loop
!next:  lda frame
        sta drawn_at
        rts
}
elapsed: { // A = frames elapsed since the last call
        lda frame
        tax
        sec
        sbc seen
        stx seen
        sta draw_frames
        rts
}
scene_solid: {
        lda #0
        sta mode3d
        sta spron
        jsr clear_buffers
        lda #1+2+4+8+16+32
        sta mlevel
        ldx #14
        jsr scene_name
        jsr scene_start
        lda am                   // no shape yet (space pressed during the introduction): circle
        bne !+
        lda #4
!:      jsr load_list
        jsr swap
        lda #$18
        sta next16
        lda #1
        sta spron
!loop:
        jsr elapsed
        sta t3
        clc
        adc rot
        sta rot
        lda rot2
        sec
        sbc t3
        sbc t3
        sta rot2
        jsr shape_morph
        ldx am
        beq !g+                  // point list of the new shape halfway through the morph
        lda morph
        beq !+
        cmp #48
        bcs !+
!g:     ldx listn
!:      txa
        jsr load_list
        jsr list_radii
        jsr clear_buf
        // outer shape: bit plane 01
        ldx #$40
        ldy #1
        jsr masks
        lda beat
        clc
        adc scale_out
        ldx rot
        ldy #1
        jsr draw_shape
        // inner shape: bit plane 10, fewer points, turns the other way and breathes
        ldx #$80
        ldy #2
        jsr masks
        ldx rot2
        lda sinb,x
        lsr
        lsr
        lsr
        lsr
        adc scale_in
        ldy plist
        jsr draw_shape
        jsr fill_buf
        jsr swap
        jsr scene_next
        bcs !+
        jmp !loop-
!:      lda #0
        sta spron
        rts
}
// X = mask of the 1st pixel ($40 or $80), Y = mask of the 4th
masks: {
        stx msk0
        txa
        lsr
        lsr
        sta msk1
        lsr
        lsr
        sta msk2
        sty msk3
        rts
}
// A = scale, X = rotation (0-255), Y = step in the point list
draw_shape: {
        :SetMul(e1p,e2p)
        stx rot_off
        sty pt_step
        lda #>SQ64               // this table already adds 64
        sta m1+1
        ldx #0
        stx ei
!pt:    stx nit
        ldy klc,x                // r' = r * scale / 128
        lda rcur,y
        ora #$80
        tay
        :Mul(e1p,e2p)
        :SetMul(m1,m2)
        lda alc,x
        clc
        adc rot_off
        tax
        ldy cosb,x
        :Mul(m1,m2)
        lsr
        ldy ei
        sta px,y
        ldy sinb,x
        :Mul(m1,m2)
        ldy ei
        sta py,y
        inc ei
        lda nit
        clc
        adc pt_step
        tax
        cpx nlist
        bcc !pt-
        lda #>SQ
        sta m1+1
        ldy ei                   // close the outline
        lda px
        sta px,y
        lda py
        sta py,y
}
// Edges ei-1 .. 0: one pixel per column, over [x1,x2[: every column gets an even number of points.
// 8.8 slope = dy * 256/dx from the quarter-square table, then four unrolled pieces, one per pixel of the byte.
edges: {
!next_edge: dec ei
        bpl !+
        rts
!:      ldy ei
        lda px+1,y
        sec
        sbc px,y
        beq !next_edge-
        bcs !right+
        eor #$ff
        adc #1
        sta ddx
        ldx px+1,y
        lda py,y
        sta yy2
        lda py+1,y
        sta yy1
        jmp !+
!right: sta ddx
        ldx px,y
        lda py+1,y
        sta yy2
        lda py,y
        sta yy1
!:      lda mcl,x
        sta cp
        lda mch,x
        ora bufhi
        sta cp+1
        lda entry,x
        sta jump+1
        ldx ddx
        cpx #1                   // a single point: no slope
        beq !go+
        lda yy2                  // |dy| * 256/dx
        sec
        sbc yy1
        ror ty                   // bit 7 = 1: downwards
        bmi !+
        eor #$ff
        adc #1
!:      sta t0
        sec
        sbc inverse,x
        tay
        lda t0
        clc
        adc inverse,x
        tax
        lda CA1l,x
        sec
        sbc CA2l,y
        sta sl
        lda CA1h,x
        sbc CA2h,y
        ldx ddx
        cpx #16
        bcc !+
        lsr                      // inverse x 8 for long edges
        ror sl
        lsr
        ror sl
        lsr
        ror sl
!:      sta sh
        clc
        bit ty
        bmi !go+
        lda #0                   // upwards: negative slope, carry set to 1
        sec
        sbc sl
        sta sl
        lda #0
        sbc sh
        sta sh
        sec
!go:    lda #128
        sta fr
        ldy yy1
jump:   jmp ph0
}
// The carry stays constant (0 going down, 1 going up): no clc needed
.align $100
ph0:    lda (cp),y
        eor msk0: #$40
        sta (cp),y
        dex
        beq edge_done
        lda fr
        adc sl
        sta fr
        tya
        adc sh
        tay
ph1:    lda (cp),y
        eor msk1: #$10
        sta (cp),y
        dex
        beq edge_done
        lda fr
        adc sl
        sta fr
        tya
        adc sh
        tay
ph2:    lda (cp),y
        eor msk2: #$04
        sta (cp),y
        dex
        beq edge_done
        lda fr
        adc sl
        sta fr
        tya
        adc sh
        tay
ph3:    lda (cp),y
        eor msk3: #$01
        sta (cp),y
        dex
        beq edge_done
        lda fr
        adc sl
        sta fr
        tya
        adc sh
        tay
        lda cp                   // next column
        eor #$80
        sta cp
        bmi ph0
        inc cp+1
        bne ph0                  // always
edge_done: jmp edges
.errorif floor(ph0/256) != floor(ph3/256), "plotter crosses a page"
entry:  .fill 64, <List().add(ph0,ph1,ph2,ph3).get(mod(i,4))

// ------------------------------------------------------------------ 3: 3D supershape, 11 x 40 points, hidden back faces
// X = r1(th) cos(th) . r2(ph) cos(ph)    Y = r1(th) sin(th) . r2(ph) cos(ph)    Z = r2(ph) sin(ph)
// then tilt: screen y = Y sin(tilt) + Z cos(tilt), tilt from -17 to 54 degrees
scene_3d: {
        lda #1
        sta mode3d
        lda #0
        sta spron
        jsr clear_buffers
        lda #2+4+8               // quiet scene: no drums
        sta mlevel
        ldx #28
        jsr scene_name
        jsr scene_start
        jsr swap
        lda #$08
        sta next16
        lda #1
        sta spron
!loop:
        lda nlist3
        jsr load_list
        jsr elapsed
        sta t3
        clc
        adc rot
        sta rot
        lda t3
        lsr
        adc rot2
        sta rot2
        jsr shape_morph
        jsr draw_3d
        jsr swap
        jsr scene_next
        bcs !+
        jmp !loop-
!:      lda #0
        sta spron
        rts
}
draw_3d: {
        jsr list_radii
        jsr clear_buf
        // 40 meridians: ax = r cos, bz = r sin (depth), by = bz * sin(tilt)
        ldx rot2
        lda sinT,x
        :SetMul(e1p,e2p)
        ldx merid
!m:     stx nit
        ldy klc,x
        lda rcur,y
        :SetMul(m1,m2)
        lda alc,x
        clc
        adc rot
        tax
        ldy cosb,x
        :Mul(m1,m2)
        eor #$80
        ldy nit
        sta ax,y
        ldy sinb,x
        :Mul(m1,m2)
        eor #$80
        ldx nit
        sta bz,x
        tay
        :Mul(e1p,e2p)
        eor #$80
        sta by,x
        dex
        bpl !m-
        // scale: the largest radius of the parallels fills the picture
        ldx #10
        lda #0
        sta t0
!:      lda phi,x
        and #127
        tay
        lda rcur,y
        cmp t0
        bcc !p+
        sta t0
!p:     dex
        bpl !-
        ldx t0
        lda invmx,x
        ldy is_pal
        bne !+
        lsr                      // 60 Hz: x 7/8
        lsr
        lsr
        eor #$ff
        sec
        adc invmx,x
!:      sec
        sbc #7                   // room for the pulse
        clc
        adc beat
        sta scale
        // parallels
        lda #10
        sta jring
!j:     ldx jring
        lda phi,x                // even angle, -28..28 out of 128
        and #127
        tay
        lda scale
        :SetMul(m1,m2)
        lda rcur,y
        ora #$80
        tay
        :Mul(m1,m2)              // r2, 0..62
        :SetMul(m1,m2)
        lda phi,x
        asl
        tax
        ldy sinb,x
        :Mul(m1,m2)              // Z
        sta t0
        ldy cosb,x
        :Mul(m1,m2)              // radius of the parallel
        sta t1
        lda t0
        :SetMul(m1,m2)
        ldx rot2
        ldy cosT,x
        :Mul(m1,m2)
        sta sj
        dec sj                   // the carry is 1 when this is added
        // visibility threshold: a point is seen only if r sin(th) > tan(ph) tan(tilt)
        lda tanT,x
        :SetMul(m1,m2)
        ldx jring
        ldy tanph,x
        :Mul(m1,m2)              // 21 = 1.0
        bmi !neg+
        cmp #21
        bcc !+
        lda #21
        bne !+
!neg:   cmp #256-21
        bcs !+
        lda #256-21
!:      sta t0
        asl
        clc
        adc t0
        asl                      // x 6
        eor #$80
        sta threshold
        lda t1                   // multiply by the radius of the parallel: addresses patched into the loop
        eor #$80
        sta f1
        sta f3
        eor #$ff
        clc
        adc #1
        sta f2
        sta f4
        ldx merid
!i:     lda bz,x
        cmp threshold
        bcc !hidden+             // from here on C = 1 to the end
        stx nit
        ldy by,x
        lda f1: SQ64,y
        sbc f2: SQ,y
        adc sj
        sta ty
        ldy ax,x
        lda f3: SQ64,y
        sec
        sbc f4: SQ,y
        tax
        ldy ty
        lda hcl,x
        sta cp
        lda hch,x
        ora bufhi
        sta cp+1
        lda (cp),y
        ora hbit,x
        sta (cp),y
        ldx nit
!hidden: dex
        bpl !i-
        dec jring
        bmi !+
        jmp !j-
!:      rts
phi:    .byte $e4,$e9,$ef,$f5,$fa,0,6,11,17,23,28
}
