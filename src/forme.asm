// Superformula: r(phi) = ( |cos(m phi/4)|^n2 + |sin(m phi/4)|^n3 )^(-1/n1)
// Computed in logarithms (1/256 octave), 128 angles, one small step per call.
// n1 = k1/2, n2 = k2/2, n3 = k3/2.

// 16 x 8 -> 24 bits: p2:p1:p0 = mh:ml * mn
mul168: lda #0
        sta p1
        sta p2
        ldx #8
!l:     lsr mn
        bcc !n+
        clc
        lda p1
        adc ml
        sta p1
        lda p2
        adc mh
        sta p2
!n:     ror p2
        ror p1
        ror p0
        dex
        bne !l-
        rts

forme_etape: {
        lda etat
        beq tirer
        cmp #1
        bne !+
        jmp point
!:      cmp #2
        bne !+
        jmp norm
!:      rts
tirer:  lda norme                // 1 at 50 Hz, 0 at 60 Hz (less time: 9 branches at most)
        beq !+
        lda #1
!:      clc
        adc #8
        jsr aleamod
        clc
        adc #2
        sta pm                   // m = 2..10 (11 and 12 do not fit in 3 frames per drawing)
        lda #16
        jsr aleamod
        tax
        lda choixk1,x
        sta pk1
        lda #30
        jsr aleamod
        clc
        adc #1
        sta pk2
        jsr alea
        and #3
        beq !libre+
!egal:  lda pk2
        jmp !p+
!libre: lda pm
        and #1
        bne !egal-               // odd m: n3 = n2, otherwise the curve does not close
        lda #30
        jsr aleamod
        clc
        adc #1
!p:     sta pk3
        lda #0
        sta kk
        sta phl
        sta phh
        sta gmaxl
        sta gmaxh
        inc etat
        rts

point:  // phase = m * 2k: bits 0-7 within the quarter wave, bit 8 = even or odd quarter
        ldy phl
        lda phh
        lsr
        bcs !imp+
        lda lcosl,y
        sta ml
        lda lcosh,y
        sta mh
        lda lsinl,y
        sta suml
        lda lsinh,y
        sta sumh
        jmp !m+
!imp:   lda lsinl,y
        sta ml
        lda lsinh,y
        sta mh
        lda lcosl,y
        sta suml
        lda lcosh,y
        sta sumh
!m:     lda pk2
        sta mn
        jsr mul168
        lsr p2                   // n2 = k2/2
        ror p1
        ror p0
        lda p0
        sta l1l
        lda p1
        sta l1h
        lda suml
        sta ml
        lda sumh
        sta mh
        lda pk3
        sta mn
        jsr mul168
        lsr p2
        ror p1
        ror p0
        // minimum of the two (negative logs), and their difference
        lda p0
        sec
        sbc l1l
        sta t0
        lda p1
        sbc l1h
        bcs !min1+
        // L2 smaller: difference = L1-L2
        lda l1l
        sec
        sbc p0
        sta t0
        lda l1h
        sbc p1
        sta t1
        lda p0
        sta l1l
        lda p1
        sta l1h
        jmp !corr+
!min1:  sta t1
!corr:  ldx #0
        lda t1
        cmp #8
        bcs !loin+
        // difference/8 -> table of log2(1+2^-d)
        lsr
        ror t0
        lsr
        ror t0
        lsr
        ror t0
        ldy t0
        ldx corr,y
!loin:  stx t2
        // sum = L1 + 256 - corr
        lda l1l
        sec
        sbc t2
        sta ml
        lda l1h
        sbc #0
        clc
        adc #1
        sta mh
        ldx pk1
        lda invk1,x
        sta mn
        jsr mul168
        lda p2
        cmp #$40
        bcc !+
        lda #$ff
        sta p1
        sta p2
        bne !r+
!:      asl p0
        rol p1
        rol p2
        asl p0
        rol p1
        rol p2
!r:     ldx kk
        lda p1
        sta Gl,x
        lda p2
        sta Gh,x
        txa                      // r(-phi) = r(phi): 65 points are enough
        eor #$7f
        tay
        iny
        bmi !+                   // k = 0: no mirror
        lda p1
        sta Gl,y
        lda p2
        sta Gh,y
!:      lda p2
        // log r = +G: (sum)^(-1/n1), and the log of the sum is negative
        cmp gmaxh
        bcc !+
        bne !max+
        lda p1
        cmp gmaxl
        bcc !+
!max:   lda p1
        sta gmaxl
        lda p2
        sta gmaxh
!:      lda pm                   // phase += 2m
        asl
        clc
        adc phl
        sta phl
        bcc !+
        inc phh
!:      inx
        stx kk
        cpx #65
        bcc !+
        lda #0
        sta kk
        sta suml
        sta sumh
        lda #255
        sta rmin
        inc etat
!:      rts

norm:   // r = 125 * 2^-(Gmax-G), 8 points per call
        ldx kk
!b:     lda gmaxl
        sec
        sbc Gl,x
        tay
        lda gmaxh
        sbc Gh,x
        sta t0
        cmp #5
        lda #6                   // smallest radius allowed
        bcs !pose+
        lda expo,y
        ldy t0
        beq !f+
!d:     lsr
        dey
        bne !d-
!f:     cmp #6
        bcs !pose+
        lda #6
!pose:  sta rN,x
        cmp rmin
        bcs !+
        sta rmin
!:      clc
        adc suml
        sta suml
        bcc !+
        inc sumh
!:      inx
        txa
        and #7
        bne !b-
        stx kk
        txa
        bpl !fin+
        // reject shapes that are too thin (mean < 44) or too round
        lda #0
        sta kk
        lda sumh
        cmp #22
        bcc !rejet+
        lda rmin
        cmp #104
        bcs !rejet+
        lda #3
        sta etat
!fin:   rts
!rejet: lda #0
        sta etat
        rts
}

// m1/m2 pointers to multiply by A (signed)
.macro PoseMul(a,b) {
        eor #$80
        sta a
        eor #$ff
        clc
        adc #1
        sta b
}
// A = y * b / 128, with y + 128 in Y (signed result)
.macro Mul(a,b) {
        lda (a),y
        sec
        sbc (b),y
}

// Continuous morphing: called on every loop. A new shape starts every second bar.
forme_vie: {
        lda morph
        bne !avance+
        lda etat
        cmp #3
        bne !fin+
        lda mbars
        cmp mbar
        beq !fin+
        lsr
        bcs !fin+
        lda mbars
        sta mbar
        // rA <- rB, rB <- rN
        ldx #127
!:      lda rB,x
        sta rA,x
        lda rN,x
        sta rB,x
        sec
        sbc rA,x
        eor #$80
        sta rD,x
        dex
        bpl !-
        ldx #3
!:      lda pm,x
        sta am,x
        dex
        bpl !-
        inc hud
        inc nfig
        lda #0
        sta etat
        lda #1
        sta morph
        lda image
        sta mdern
        lda #0                   // start at t = 0, otherwise the shape jumps for one frame
        :PoseMul(n1p,n2p)
        lda partie               // new shape, new colours (except during the introduction and fades)
        bmi !fin+
        lda fade
        ora fadeb
        bne !fin+
        jmp palette_douce
!fin:   rts
!avance:
        lda image
        tax
        sec
        sbc mdern
        stx mdern
        clc
        adc morph
        cmp #96
        bcs !bout+
        sta morph
        tax
        lda ease,x
        :PoseMul(n1p,n2p)
        rts
!bout:  lda #0
        sta morph
        ldx #127
!:      lda rB,x
        sta rA,x
        lda #$80
        sta rD,x
        dex
        bpl !-
        rts
}
// Load point list number A (2..12 = shape with A branches, 0 and 1 = 3D) unless it is already loaded
charge_liste: {
        cmp listn
        bne !+
        rts
!:      sta listn
        tax
        lda lnb,x
        sta nlist
        lda lpas,x
        sta plist
        lda lkl,x
        sta lp
        lda lkh,x
        sta lp+1
        ldy nlist
        dey
!:      lda (lp),y
        sta klc,y
        dey
        bpl !-
        lda lal,x
        sta lp
        lda lah,x
        sta lp+1
        ldy nlist
        dey
!:      lda (lp),y
        sta alc,y
        dey
        bpl !-
        lda #0
        sta rfait
        rts
}
// current radius of the listed points only; nothing to do when the shape is idle
rayons_liste: {
        lda morph
        bne !+
        lda rfait
        bne !fin+
        inc rfait
        bne !c+
!:      lda #0
        sta rfait
!c:     ldx nlist
        dex
!:      stx nit
        ldy klc,x
        ldx rD,y
        stx ty
        tya
        tax
        ldy ty
        :Mul(n1p,n2p)
        clc
        adc rA,x
        sta rcur,x
        ldx nit
        dex
        bpl !-
!fin:   rts
}
// 16 angles per call, with the log for the tunnel
rayons_tranche: {
        ldx mslice
        lda #16
        sta t0
!:      ldy rD,x
        :Mul(n1p,n2p)
        clc
        adc rA,x
        sta rcur,x
        tay
        lda logr,y
        sta LL,x
        dex
        bpl !+
        ldx #127
!:      dec t0
        bne !--
        stx mslice
        rts
}
// compute a whole shape (at start)
forme_complete: {
!:      jsr forme_etape
        lda etat
        cmp #3
        bne !-
        rts
}
