// Seed: CIA timers, jiffies, raster line, TOD/CPU phase, SID noise, plus the previous seed
// (kept at $CFF0: two runs without a power cycle always give two different draws).
seed_init: {
        lda SEED
        clc
        adc #$9d
        eor $dc04
        sta rnd
        lda SEED+1
        adc #$37
        eor $dc05
        eor $a2
        sta rnd+1
        lda $dc08                // restart TOD reading
        lda #1
        sta $dd08
        // SID: free-running noise on voice 3
        lda #$ff
        sta $d40e
        sta $d40f
        lda #$80
        sta $d412
        // RAM that was never initialised
        ldx #0
!:      lda $c000,x
        jsr stir
        lda $cf00,x
        jsr stir
        inx
        bne !-
        // wait for two TOD ticks (mains): their phase is random against the CPU
        ldy #2
!t:     lda $dc08
        sta t0
        ldx #0
        stx t1
!w:     inx
        bne !+
        inc t1
        beq !give_up+            // TOD stopped: do not hang
!:      lda $dc08
        cmp t0
        beq !w-
!give_up:
        txa
        jsr stir
        lda $d41b
        jsr stir
        lda $dc04
        jsr stir
        lda $d012
        jsr stir
        dey
        bne !t-
        lda #0
        sta $d412
        lda rnd
        ora rnd+1
        bne !+
        inc rnd
!:      lda rnd
        sta SEED
        sta seed0
        lda rnd+1
        sta SEED+1
        sta seed0+1
        rts
stir:   eor rnd
        sta rnd
        jmp rand
}
// 16-bit xorshift (7,9,8): A = pseudo-random byte; X, Y preserved
rand:   lda rnd+1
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
// A = number from 0 to A-1 (A <= 255)
rand_mod: {
        sta mn
        jsr rand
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
