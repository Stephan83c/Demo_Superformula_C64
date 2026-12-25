// ------------------------------------------------------------------ scene sequencing
choisir_partie: {
!:      lda #3
        jsr aleamod
        cmp partie
        beq !-
        sta partie
        rts
}
// common to all scenes
debut_partie: {
        jsr palette_nette
        lda #0
        sta fadeb
        sta fini
        lda #4
        sta fade
        jsr applique
        lda image
        sta vu
        sta vud
        sta fadet
        lda #$ff
        sta listn
        lda mbars
        sta bar0
        rts
}
// C = 1 when the fade-out is over
suite_partie: {
        jsr maj_hud
        jsr fondu
        jsr enchaine
        lda fini
        bne !sortie+
        lda touche
        cmp #1
        bne !+
        lda #2
        sta touche
        jsr alea                 // the moment of the key press also stirs the random generator
        lda rnd
        eor $dc04
        sta rnd
        jmp !go+
!:      lda mbars
        sec
        sbc bar0
        cmp #NBARS
        bcc !non+
!go:    lda #1
        sta fini
        lda #4
        sta fadeb
!non:   clc
        rts
!sortie: lda fade
        cmp #4
        bne !non-
        jsr attend_image         // the black colours are on screen
        jsr attend_image
        sec
        rts
}
attend_image: {
        lda image
!:      cmp image
        beq !-
        rts
}

// ------------------------------------------------------------------ 0: introduction
partie_intro: {
        lda #1                   // plain background, light text
        sta mode3d
        lda #4+8                 // pad and melody
        sta mniv
        jsr debut_partie
        lda #0
        sta pal
        lda #<t_intro
        sta m1                   // temporary read pointer
        lda #>t_intro
        sta m1+1
!tour:  jsr forme_complete
        // one letter per frame
        ldy #0
        lda (m1),y
        cmp #$ff
        beq !attend+
        sta t3                   // row
        inc m1
        bne !+
        inc m1+1
!:      ldx t3
        lda rang40,x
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
!lettre: ldy #0
        lda (m1),y
        inc m1
        bne !+
        inc m1+1
!:      cmp #$fe
        beq !tour-
        ldy npt
        sta (tp),y
        inc npt
        lda #$20
        cmp (tp),y
        beq !+
        jsr attend_image
!:      jsr fondu
        jmp !lettre-
!attend:
        lda #>SQ
        sta m1+1
        lda #0
        sta tex
vagues: jsr attend_image
        // colour wave over the letters
        inc tex
        lda tex
        and #3
        bne !+
        jsr vague
!:      lda tex
        cmp #60
        bne !+
        lda #1
        sta spron
!:      jsr suite_partie
        bcs !fin+
        jsr forme_vie
        jsr rayons_tranche
        lda mbars
        cmp #6
        bcc vagues
        lda fini
        bne vagues
        inc fini
        lda #4
        sta fadeb
        bne vagues
!fin:   rts
vague:  lda tex
        lsr
        lsr
        tax
        ldy #0
!:      txa
        and #15
        stx t0
        tax
        lda degrade,x
        .for (var r=0;r<20;r+=1) .if (r==3||r==8||r==10||r==12||r==15) sta $d800+r*40,y
        ldx t0
        inx
        iny
        cpy #40
        bne !-
        rts
}
degrade: .byte 6,6,4,14,3,13,1,1,1,1,7,10,8,2,9,6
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
partie_tunnel: {
        lda #0
        sta mode3d
        sta spron
        lda #1+2+4+8+32
        sta mniv
        ldx #0
        jsr nom_partie
        jsr debut_partie
        jsr alea                 // random speed and direction
        and #3
        tax
        lda vit,x
        sta vtemps
        jsr alea
        and #3
        tax
        lda vro,x
        sta vrot
        ldx #0                   // first drawing before switching the screen on
        jsr table
        ldx #0
        jsr tunnel
        lda #D018P
        sta haut18
        lda #$18
        sta haut16
        lda image
        sta vum
!boucle:
!:      lda image                // frame already gone: carry on, a small delay is caught up
        cmp vum
        beq !-
        sta vum
        jsr ecoule
        lda rot
        lsr
        tax
        jsr tunnel               // starts right after IRQ B and stays ahead of the beam: no tearing
        jsr table                // for the next frame
        jsr forme_vie
        jsr rayons_tranche
        lda fade
        cmp fadeb
        bne !suite+
        lda rangs                // time taken by the colours
        bne !suite+
!:      lda $d012                // spare time: next shape
        cmp #90
        bcc !suite+
        cmp #195
        bcs !suite+
        bit $d011
        bmi !suite+
        lda etat
        cmp #3
        beq !suite+
        jsr forme_etape
        jmp !-
!suite:
        lda battement            // the tunnel speeds up on the bass drum
        lsr
        ldx vtemps
        bpl !+
        eor #$ff
        sec
!:      adc vtemps
        clc
        adc temps
        sta temps
        lda rot
        clc
        adc vrot
        sta rot
        jsr suite_partie
        bcc !boucle-
        lda #0
        sta spron
        rts
vit:    .byte 1,2,$fe,$ff
vro:    .byte 1,$ff,2,$fe
}

// ------------------------------------------------------------------ 2: two nested solid shapes
// Show the drawn buffer at a fixed rate: 3 frames per drawing. The time left is used to compute the
// next shape (at least one step every 4 drawings).
.const CADENCE=3
echange: {
        ldx #D018A
        lda bufhi
        cmp #>BUFA
        beq !+
        ldx #D018B
!:      stx haut18
        eor #>(BUFA^BUFB)
        sta bufhi
        lda image
        sta cs
        inc force
        lda force
        and #3
        beq !calcul+
libre:  lda image                // has the IRQ picked up the new buffer?
        cmp cs
        beq !calcul+
        sec
        sbc vud
        cmp #CADENCE
        bcs !suite+
!calcul: lda rangs
        beq !+
        jsr enchaine.peindre
        jmp libre
!:      jsr forme_etape
        jmp libre
!suite: lda image
        sta vud
        rts
}
ecoule: { // A = frames elapsed since the last call
        lda image
        tax
        sec
        sbc vu
        stx vu
        sta cadence
        rts
}
partie_plein: {
        lda #0
        sta mode3d
        sta spron
        jsr vide_tampons
        lda #1+2+4+8+16+32
        sta mniv
        ldx #14
        jsr nom_partie
        jsr debut_partie
        lda am                   // no shape yet (space pressed during the introduction): circle
        bne !+
        lda #4
!:      jsr charge_liste
        jsr echange
        lda #$18
        sta haut16
        lda #1
        sta spron
!boucle:
        jsr ecoule
        sta t3
        clc
        adc rot
        sta rot
        lda rot2
        sec
        sbc t3
        sbc t3
        sta rot2
        jsr forme_vie
        ldx am
        beq !g+                  // point list of the new shape halfway through the morph
        lda morph
        beq !+
        cmp #48
        bcs !+
!g:     ldx listn
!:      txa
        jsr charge_liste
        jsr rayons_liste
        jsr vide
        // outer shape: bit plane 01
        ldx #$40
        ldy #1
        jsr masques
        lda battement
        clc
        adc echext
        ldx rot
        ldy #1
        jsr figure
        // inner shape: bit plane 10, fewer points, turns the other way and breathes
        ldx #$80
        ldy #2
        jsr masques
        ldx rot2
        lda sinb,x
        lsr
        lsr
        lsr
        lsr
        adc echint
        ldy plist
        jsr figure
        jsr remplit
        jsr echange
        jsr suite_partie
        bcs !+
        jmp !boucle-
!:      lda #0
        sta spron
        rts
}
// X = mask of the 1st pixel ($40 or $80), Y = mask of the 4th
masques: {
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
figure: {
        :PoseMul(e1p,e2p)
        stx rota
        sty pas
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
        :PoseMul(m1,m2)
        lda alc,x
        clc
        adc rota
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
        adc pas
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
aretes: {
!suiv:  dec ei
        bpl !+
        rts
!:      ldy ei
        lda px+1,y
        sec
        sbc px,y
        beq !suiv-
        bcs !dr+
        eor #$ff
        adc #1
        sta ddx
        ldx px+1,y
        lda py,y
        sta yy2
        lda py+1,y
        sta yy1
        jmp !+
!dr:    sta ddx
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
        lda entree,x
        sta saut+1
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
saut:   jmp ph0
}
// The carry stays constant (0 going down, 1 going up): no clc needed
.align $100
ph0:    lda (cp),y
        eor msk0: #$40
        sta (cp),y
        dex
        beq finar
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
        beq finar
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
        beq finar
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
        beq finar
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
finar:  jmp aretes
.errorif floor(ph0/256) != floor(ph3/256), "traceur a cheval sur deux pages"
entree: .fill 64, <List().add(ph0,ph1,ph2,ph3).get(mod(i,4))

// ------------------------------------------------------------------ 3: 3D supershape, 11 x 40 points, hidden back faces
// X = r1(th) cos(th) . r2(ph) cos(ph)    Y = r1(th) sin(th) . r2(ph) cos(ph)    Z = r2(ph) sin(ph)
// then tilt: screen y = Y sin(tilt) + Z cos(tilt), tilt from -17 to 54 degrees
partie_3d: {
        lda #1
        sta mode3d
        lda #0
        sta spron
        jsr vide_tampons
        lda #2+4+8               // quiet scene: no drums
        sta mniv
        ldx #28
        jsr nom_partie
        jsr debut_partie
        jsr echange
        lda #$08
        sta haut16
        lda #1
        sta spron
!boucle:
        lda nlist3
        jsr charge_liste
        jsr ecoule
        sta t3
        clc
        adc rot
        sta rot
        lda t3
        lsr
        adc rot2
        sta rot2
        jsr forme_vie
        jsr dessin_3d
        jsr echange
        jsr suite_partie
        bcs !+
        jmp !boucle-
!:      lda #0
        sta spron
        rts
}
dessin_3d: {
        jsr rayons_liste
        jsr vide
        // 40 meridians: ax = r cos, bz = r sin (depth), by = bz * sin(tilt)
        ldx rot2
        lda sinT,x
        :PoseMul(e1p,e2p)
        ldx merid
!m:     stx nit
        ldy klc,x
        lda rcur,y
        :PoseMul(m1,m2)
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
        ldy norme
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
        adc battement
        sta echelle
        // parallels
        lda #10
        sta jring
!j:     ldx jring
        lda phi,x                // even angle, -28..28 out of 128
        and #127
        tay
        lda echelle
        :PoseMul(m1,m2)
        lda rcur,y
        ora #$80
        tay
        :Mul(m1,m2)              // r2, 0..62
        :PoseMul(m1,m2)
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
        :PoseMul(m1,m2)
        ldx rot2
        ldy cosT,x
        :Mul(m1,m2)
        sta sj
        dec sj                   // the carry is 1 when this is added
        // visibility threshold: a point is seen only if r sin(th) > tan(ph) tan(tilt)
        lda tanT,x
        :PoseMul(m1,m2)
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
        sta seuil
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
        cmp seuil
        bcc !cache+              // from here on C = 1 to the end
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
!cache: dex
        bpl !i-
        dec jring
        bmi !+
        jmp !j-
!:      rts
phi:    .byte $e4,$e9,$ef,$f5,$fa,0,6,11,17,23,28
}
