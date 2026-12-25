// Graine : horloges CIA, jiffies, ligne raster, dephasage TOD/processeur, bruit du SID, plus la graine precedente
// (conservee en $CFF0 : deux lancements sans couper le courant donnent toujours deux tirages differents).
graine_init: {
        lda GRAINE
        clc
        adc #$9d
        eor $dc04
        sta rnd
        lda GRAINE+1
        adc #$37
        eor $dc05
        eor $a2
        sta rnd+1
        lda $dc08                // relance la lecture du TOD
        lda #1
        sta $dd08
        // SID : bruit libre en voix 3
        lda #$ff
        sta $d40e
        sta $d40f
        lda #$80
        sta $d412
        // RAM jamais initialisee
        ldx #0
!:      lda $c000,x
        jsr brasse
        lda $cf00,x
        jsr brasse
        inx
        bne !-
        // attendre deux tops du TOD (secteur) : leur phase est aleatoire face au processeur
        ldy #2
!t:     lda $dc08
        sta t0
        ldx #0
        stx t1
!w:     inx
        bne !+
        inc t1
        beq !abandon+            // TOD arrete : ne pas bloquer
!:      lda $dc08
        cmp t0
        beq !w-
!abandon:
        txa
        jsr brasse
        lda $d41b
        jsr brasse
        lda $dc04
        jsr brasse
        lda $d012
        jsr brasse
        dey
        bne !t-
        lda #0
        sta $d412
        lda rnd
        ora rnd+1
        bne !+
        inc rnd
!:      lda rnd
        sta GRAINE
        sta seed0
        lda rnd+1
        sta GRAINE+1
        sta seed0+1
        rts
brasse: eor rnd
        sta rnd
        jmp alea
}
// xorshift 16 bits (7,9,8) : A = octet pseudo-aleatoire ; X, Y conserves
alea:   lda rnd+1
        lsr
        lda rnd
        ror
        eor rnd+1
        sta rnd+1
        ror
        eor rnd
        sta rnd
        eor rnd+1
        sta rnd+1
        eor rnd
        rts
// A = nombre de 0 a A-1 (A <= 255)
aleamod: {
        sta mn
        jsr alea
        sta mh
        lda #0
        ldy #8
!:      lsr mh
        bcc !n+
        clc
        adc mn
!n:     ror
        dey
        bne !-
        rts
}
