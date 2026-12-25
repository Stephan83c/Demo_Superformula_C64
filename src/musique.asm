// ------------------------------------------------------------------ music composed from the seed
// Natural minor, quarter note = 125, 16 sixteenth notes of 6 frames per bar, 4 looping chords.
// Voice 1: drums + bass   Voice 2: arpeggiated pad   Voice 3: melody alone, with glide, vibrato and echo
// Only voice 1 is cut dead before a note; voices 2 and 3 keep their release (a less dry sound).
.const TEMPO=6
.const NPROG=8
mus_init: {
        // the SID clock is faster at 60 Hz: frequencies x 247/256 to keep the pitch
        lda is_pal
        bne !done+
        ldy #95
!:      lda freql,y
        sta ml
        lda freqh,y
        sta mh
        lda #247
        sta mn
        jsr mul168
        lda p1
        sta freql,y
        lda p2
        sta freqh,y
        dey
        bpl !-
!done:
        ldx #$18
        lda #0
!:      sta $d400,x
        dex
        bpl !-
        lda #$1f
        sta $d418
        lda #$86                 // voices 2 and 3 through the filter, moderate resonance
        sta $d417
        lda #12
        jsr rand_mod
        sta mkey
        jsr compose
        lda #0
        sta mtick
        sta mbars
        lda #15
        sta mstep
        lda #$ff                 // the 1st bar will be bar 0
        sta mbars
        rts
}
// new chord sequence, new patterns (also called every 32 bars, from the IRQ: kept short, ~3,000 cycles)
compose: {
        lda #NPROG
        jsr rand_mod
        asl
        asl
        tax
        ldy #0
!:      lda progs,x
        sta prog,y
        inx
        iny
        cpy #4
        bne !-
        // bass: one rhythm out of 4
        jsr rand
        and #3
        asl
        asl
        asl
        asl
        tax
        ldy #0
!:      lda bass_pats,x
        sta barpat,y
        inx
        iny
        cpy #16
        bne !-
        jsr rand
        and #3
        asl
        asl
        asl
        asl
        tax
        ldy #0
!:      lda arp_pats,x
        sta arppat,y
        inx
        iny
        cpy #16
        bne !-
        jsr rand
        and #3
        asl
        asl
        tax
        ldy #0
!:      lda arp_orders,x
        sta arpseq,y
        inx
        iny
        cpy #4
        bne !-
        jsr rand
        and #1
        tax
        lda waves,x
        sta leadw
        jsr rand
        and #3
        tax
        lda arp_speed,x
        sta arpv
        // melody: two 16-step phrases; strong beats on the chord, weak beats by neighbouring degrees
        ldx #0
        lda #4
        sta mt2                  // previous degree
!phrase: jsr rand
        and #7
        asl
        tay
        lda rhythms,y
        sta mt0
        lda rhythms+1,y
        sta mt1
!step:  lda #0
        asl mt1
        rol mt0
        bcc !none+
        txa
        and #3
        bne !weak+
        jsr rand
        and #7
        tay
        lda strong_deg,y
        bne !set+
!weak:  jsr rand
        lsr
        lda mt2
        bcs !up+
        sbc #0                   // C=0: -1
        cmp #1
        bcs !set+
        lda #2
        bne !set+
!up:    adc #0                   // C=1: +1
        cmp #11
        bcc !set+
        lda #8
!set:   sta mt2
!none:  sta pattern,x
        inx
        txa
        and #15
        bne !step-
        cpx #32
        bne !phrase-
        rts
}

mus_play: {
        inc mtick
        lda mtick
        cmp #TEMPO-2
        bne !+
        jsr prepare
!:      lda mtick
        cmp #TEMPO
        bne !+
        lda #0
        sta mtick
        jsr trigger
!:      jmp modulations
}

// two frames before the next step: choose the notes, cut the voices concerned
prepare: {
        lda mstep
        clc
        adc #1
        and #15
        sta mnext
        bne !same+
        ldx mbars
        inx
        txa
        and #31
        bne !+
        cpx #0
        beq !+
        stx mt2
        jsr compose              // every 32: new composition, same key
        ldx mbars
        inx
!:      txa
        and #3
        tay
        lda prog,y
        sta mchord
        stx mbars
!same:  ldx mnext
        lda #0
        sta ev1
        sta ev2
        sta ev3
        sta evh
        // voice 1: snare, else bass drum, else bass (with or without hi-hat)
        lda mlevel
        and #16
        beq !kick+
        txa
        and #7
        cmp #4
        beq !snare+
        lda mbars                // drum roll at the end of an 8-bar phrase
        and #7
        cmp #7
        bne !kick+
        cpx #13
        bcc !kick+
!snare: lda #$82
        bne !set+
!kick:  txa
        and #3
        bne !bass+
        lda mlevel
        lsr
        bcc !bass+
        lda #$81
        bne !set+
!bass:  txa
        and #3
        cmp #2
        bne !+
        lda mlevel
        and #32
        sta evh
!:      lda mlevel
        and #2
        beq !+
        lda barpat,x
        bne !set+
!:      lda evh
        beq !v2+
        lda #$83                 // hi-hat alone
!set:   sta ev1
!v2:    lda mlevel
        and #4
        beq !v3+
        lda arppat,x
        sta ev2
!v3:    lda mlevel
        and #8
        beq !cut+
        lda mbars
        and #3
        cmp #3
        txa
        bcc !+
        ora #16
!:      tay
        lda pattern,y
        sta ev3
!cut:   lda ev1
        beq !+
        lda #0
        sta $d404
        sta $d405
        sta $d406
        sta inst1
!:      lda ev2                  // gate off, long release: the note does not vanish
        beq !+
        lda #$40
        sta $d40b
!:      lda ev3
        beq !+
        lda leadw
        and #$fe
        sta $d412
        lda #0
        sta inst3
!:      rts
}

trigger: {
        lda mnext
        sta mstep
        lda ev1
        beq !v2+
        ldx #0
        stx age1
        cmp #$80
        bcc !bass+
        and #3
        tax
        inx                      // 2 bass drum, 3 snare, 4 hi-hat
        stx inst1
        lda drum_ad-2,x
        sta $d405
        lda drum_sr-2,x
        sta $d406
        cpx #4
        beq !v2+
        lda #7
        sta beat
        bne !v2+
!bass:  // 1 = root, 2 = octave, 3 = fifth
        tay
        lda mchord
        clc
        adc bass_deg-1,y
        tax
        lda scale_notes,x
        clc
        adc mkey
        adc #19
        tax
        lda freqh,x
        sta fbass+1
        lda freql,x
        sta fbass
        lda #$0a
        sta $d405
        lda #$79
        sta $d406
        lda #1
        sta inst1
!v2:    lda ev2
        beq !v3+
        lda #$3b                 // soft attack, long release
        sta $d40c
        lda #$6b
        sta $d40d
        lda #$41
        sta $d40b
!v3:    lda ev3
        beq !done+
        // melody: degree above the chord (low chords folded up)
        lda mchord
        cmp #4
        bcc !+
        sbc #7                   // C=1
        clc
!:      adc ev3
        clc
        adc #6                   // -1 + 7: never negative
        tax
        lda scale_notes,x
        clc
        adc mkey
        adc #43
        ldx leadn
        stx leadp                // previous note, for the echo
        bne !+
        sta leadp
!:      sta leadn
        lda #0
        sta age3
        lda #$39
        sta $d413
        lda #$9a
        sta $d414
        lda leadw
        sta $d412
        lda #1
        sta inst3
!done:  rts
}

// on every frame
modulations: {
        // ---- voice 1
        lda pwl
        sta $d402
        lda pwh
        and #7
        cmp #4
        bcc !+
        eor #7
!:      adc #4
        sta $d403                // moving pulse width: rounder bass
        ldx inst1
        beq !v2+
        ldy age1
        inc age1
        bne !+
        dec age1
!:      dex
        bne !drum+
        cpy #0                   // bass: first frame is noise when there is a hi-hat
        bne !tone+
        lda evh
        beq !tone+
        lda #$d0
        sta $d401
        lda #$81
        sta $d404
        bne !v2+
!tone:  lda fbass
        sta $d400
        lda fbass+1
        sta $d401
        lda #$41
        sta $d404
        bne !v2+
!drum:  cpy #12
        bcs !v2+
        tya
        adc drum_start-1,x       // C=0
        tay
        lda drum_freq,y
        sta $d401
        lda drum_wave,y
        sta $d404
!v2:    // ---- voice 2: arpeggiated pad
        dec arpt
        bpl !+
        lda arpv
        sta arpt
        inc arpi
!:      lda arpi
        and #3
        tax
        lda mchord
        clc
        adc arpseq,x
        tax
        lda scale_notes,x
        clc
        adc mkey
        adc #43
        tax
        lda freql,x
        sta $d407
        lda freqh,x
        sta $d408
        lda pwl
        clc
        adc #13
        sta pwl
        sta $d409
        bcc !+
        inc pwh
!:      lda pwh
        and #15
        cmp #8
        bcc !+
        eor #15                  // back and forth
!:      adc #3
        sta $d40a
        and #7
        adc #2
        sta $d411
        lda pwl
        eor #$80
        sta $d410
        // filter: slow breathing, closes under the bass drum (pumping effect)
        inc filt
        bne !+
        inc filth
!:      lda filth
        lsr
        lda filt
        ror
        tax
        lda sinb,x
        lsr
        clc
        adc #72                  // 72..199
        ldx beat
        sec
        sbc pump,x
        sta $d416
        // ---- voice 3: melody
        lda inst3
        bne !+
        rts
!:      ldx age3
        cpx #72
        bcs !hold+
        inc age3
        // echo at 3 steps (18 frames): the previous note comes back, softer every time
        txa
        beq !current+            // start: aim at the note (glide)
        cpx #18
        beq !echo1+
        cpx #27
        beq !current+
        cpx #36
        beq !echo2+
        cpx #45
        beq !current+
        cpx #60
        bne !hold+
        lda leadw                // final release, long
        and #$fe
        sta $d412
        jmp !hold+
!echo1: lda #$5a
        bne !echo+
!echo2: lda #$3b
!echo:  sta $d414
        ldx leadp
        bne !aim+
!current: ldx leadn
!aim:   lda freql,x
        sta ftarget
        lda freqh,x
        sta ftarget+1
        lda age3                 // echo: clean jump, only the start of a note glides
        cmp #2
        bcc !hold+
        lda ftarget
        sta flead
        lda ftarget+1
        sta flead+1
!hold:  // short glide: half of the gap per frame
        lda ftarget
        sec
        sbc flead
        sta mt0
        lda ftarget+1
        sbc flead+1
        sta mt1
        cmp #$80                 // signed /2
        ror mt1
        ror mt0
        lda mt0
        ora mt1
        bne !+
        lda ftarget              // arrived: exactly on the note
        sta flead
        lda ftarget+1
        sta flead+1
!:      lda flead
        clc
        adc mt0
        sta flead
        lda flead+1
        adc mt1
        sta flead+1
        // light vibrato (3 to 4 cents), on held notes only
        lda #0
        sta mt0
        lda age3
        cmp #24
        bcc !output+
        lda frame
        and #7
        tax
        ldy vib_amt,x
        beq !output+
        lda flead+1
        lsr
        dey
        bne !+
        lsr
!:      sta mt0
        cpx #4
        bcs !minus+
!output: lda flead
        clc
        adc mt0
        sta $d40e
        lda flead+1
        adc #0
        sta $d40f
        rts
!minus: lda flead
        sec
        sbc mt0
        sta $d40e
        lda flead+1
        sbc #0
        sta $d40f
        rts
}

// ------------------------------------------------------------------ data
progs:  .byte 0,5,2,6,  0,3,5,4,  0,6,5,6,  0,2,6,3,  0,4,5,3,  5,6,0,0,  0,5,3,4,  0,0,5,6
scale_notes: .fill 28, floor(i/7)*12 + List().add(0,2,3,5,7,8,10).get(mod(i,7))
bass_deg: .byte 0,7,4
bass_pats: .byte 0,0,1,0, 0,0,1,0, 0,0,1,0, 0,0,1,2
        .byte 0,1,1,2, 0,1,1,2, 0,1,1,2, 0,1,3,2
        .byte 0,0,1,1, 0,2,0,1, 0,0,1,1, 0,3,0,2
        .byte 1,0,2,1, 0,1,2,0, 1,0,2,1, 0,1,2,3
arp_pats: .byte 1,0,0,1, 0,0,1,0, 0,1,0,0, 1,0,1,0
        .byte 1,0,1,0, 1,0,1,0, 1,0,1,0, 1,0,1,0
        .byte 1,0,0,0, 0,0,1,0, 0,0,1,0, 0,0,0,0
        .byte 1,0,1,1, 0,1,1,0, 1,0,1,1, 0,1,1,0
arp_orders: .byte 0,2,4,7, 0,4,7,2, 7,4,2,0, 0,7,2,4
rhythms: .byte %10010010,%10001000, %10001010,%00101000, %10100010,%10100000, %10000010,%10010010
        .byte %10010000,%10010100, %10101010,%10000000, %10000000,%10100010, %10010010,%01001010
strong_deg: .byte 1,3,5,8,5,3,8,10
waves:  .byte $21,$41
arp_speed: .byte 1,2,5,5          // frames per note - 1: 5 = one note per step
vib_amt: .byte 0,1,2,1,0,1,2,1
pump:   .byte 0,6,12,20,28,36,44,50
drum_ad: .byte $0a,$0a,$04        // bass drum, snare, hi-hat
drum_sr: .byte $09,$0a,$05
drum_start: .byte 0,12,24
drum_freq: .byte $30,$18,$11,$0d,$0a,$08,$07,$06,$05,$05,$04,$04
        .byte $24,$18,$50,$48,$44,$40,$3e,$3c,$3a,$38,$38,$38
        .byte $e0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0
drum_wave: .byte $81,$41,$11,$11,$11,$11,$11,$11,$11,$11,$10,$10
        .byte $81,$41,$81,$81,$81,$81,$80,$80,$80,$80,$80,$80
        .byte $81,$81,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
.function note(n) { .return min(65535, round(16.3516*pow(2,n/12)*16777216/985248)) }
freql:  .fill 96, <note(i)
freqh:  .fill 96, >note(i)
