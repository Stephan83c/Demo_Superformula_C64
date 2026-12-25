// ------------------------------------------------------------------ musique composee a partir de la graine
//  Mineur naturel, 125 a la noire, 16 doubles croches de 6 images par mesure, 4 accords en boucle.
//  Voix 1 : batterie + basse   Voix 2 : nappe en arpege   Voix 3 : melodie seule, avec glisse, vibrato et echo
//  Seule la voix 1 est coupee net avant une note ; les voix 2 et 3 gardent leur extinction (son moins sec).
.const TEMPO=6
.const NPROG=8
mus_init: {
        // horloge du SID plus rapide en 60 Hz : frequences x 247/256 pour garder la hauteur
        lda norme
        bne !fin+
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
!fin:
        ldx #$18
        lda #0
!:      sta $d400,x
        dex
        bpl !-
        lda #$1f
        sta $d418
        lda #$86                 // voix 2 et 3 dans le filtre, resonance moderee
        sta $d417
        lda #12
        jsr aleamod
        sta mkey
        jsr compose
        lda #0
        sta mtick
        sta mbars
        lda #15
        sta mstep
        lda #$ff                 // la 1re mesure sera la mesure 0
        sta mbars
        rts
}
// nouvelle grille, nouveaux motifs (appele aussi toutes les 32 mesures, hors IRQ impossible : court, ~3 000 cycles)
compose: {
        lda #NPROG
        jsr aleamod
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
        // basse : une rythmique parmi 4
        jsr alea
        and #3
        asl
        asl
        asl
        asl
        tax
        ldy #0
!:      lda basses,x
        sta barpat,y
        inx
        iny
        cpy #16
        bne !-
        jsr alea
        and #3
        asl
        asl
        asl
        asl
        tax
        ldy #0
!:      lda arps,x
        sta arppat,y
        inx
        iny
        cpy #16
        bne !-
        jsr alea
        and #3
        asl
        asl
        tax
        ldy #0
!:      lda ordres,x
        sta arpseq,y
        inx
        iny
        cpy #4
        bne !-
        jsr alea
        and #1
        tax
        lda ondes,x
        sta leadw
        jsr alea
        and #3
        tax
        lda vitarp,x
        sta arpv
        // melodie : deux phrases de 16 pas ; temps forts sur l'accord, temps faibles par degres voisins
        ldx #0
        lda #4
        sta mt2                  // degre precedent
!phrase: jsr alea
        and #7
        asl
        tay
        lda rythmes,y
        sta mt0
        lda rythmes+1,y
        sta mt1
!pas:   lda #0
        asl mt1
        rol mt0
        bcc !rien+
        txa
        and #3
        bne !faible+
        jsr alea
        and #7
        tay
        lda forts,y
        bne !mis+
!faible: jsr alea
        lsr
        lda mt2
        bcs !haut+
        sbc #0                   // C=0 : -1
        cmp #1
        bcs !mis+
        lda #2
        bne !mis+
!haut:  adc #0                   // C=1 : +1
        cmp #11
        bcc !mis+
        lda #8
!mis:   sta mt2
!rien:  sta motif,x
        inx
        txa
        and #15
        bne !pas-
        cpx #32
        bne !phrase-
        rts
}

mus_joue: {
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
        jsr declenche
!:      jmp modulations
}

// deux images avant le pas suivant : choisir les notes, couper les voix concernees
prepare: {
        lda mstep
        clc
        adc #1
        and #15
        sta mnext
        bne !meme+
        ldx mbars
        inx
        txa
        and #31
        bne !+
        cpx #0
        beq !+
        stx mt2
        jsr compose              // tous les 32 : nouvelle composition, meme tonalite
        ldx mbars
        inx
!:      txa
        and #3
        tay
        lda prog,y
        sta mchord
        stx mbars
!meme:  ldx mnext
        lda #0
        sta ev1
        sta ev2
        sta ev3
        sta evh
        // voix 1 : caisse claire, sinon grosse caisse, sinon basse (avec ou sans charley)
        lda mniv
        and #16
        beq !gc+
        txa
        and #7
        cmp #4
        beq !cc+
        lda mbars                // roulement en fin de phrase de 8 mesures
        and #7
        cmp #7
        bne !gc+
        cpx #13
        bcc !gc+
!cc:    lda #$82
        bne !mis+
!gc:    txa
        and #3
        bne !basse+
        lda mniv
        lsr
        bcc !basse+
        lda #$81
        bne !mis+
!basse: txa
        and #3
        cmp #2
        bne !+
        lda mniv
        and #32
        sta evh
!:      lda mniv
        and #2
        beq !+
        lda barpat,x
        bne !mis+
!:      lda evh
        beq !v2+
        lda #$83                 // charley seul
!mis:   sta ev1
!v2:    lda mniv
        and #4
        beq !v3+
        lda arppat,x
        sta ev2
!v3:    lda mniv
        and #8
        beq !coupe+
        lda mbars
        and #3
        cmp #3
        txa
        bcc !+
        ora #16
!:      tay
        lda motif,y
        sta ev3
!coupe: lda ev1
        beq !+
        lda #0
        sta $d404
        sta $d405
        sta $d406
        sta inst1
!:      lda ev2                  // porte fermee, extinction longue : la note ne disparait pas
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

declenche: {
        lda mnext
        sta mstep
        lda ev1
        beq !v2+
        ldx #0
        stx age1
        cmp #$80
        bcc !basse+
        and #3
        tax
        inx                      // 2 grosse caisse, 3 caisse claire, 4 charley
        stx inst1
        lda adbat-2,x
        sta $d405
        lda srbat-2,x
        sta $d406
        cpx #4
        beq !v2+
        lda #7
        sta battement
        bne !v2+
!basse: // 1 = fondamentale, 2 = octave, 3 = quinte
        tay
        lda mchord
        clc
        adc bdeg-1,y
        tax
        lda gamme,x
        clc
        adc mkey
        adc #19
        tax
        lda freqh,x
        sta fbasse+1
        lda freql,x
        sta fbasse
        lda #$0a
        sta $d405
        lda #$79
        sta $d406
        lda #1
        sta inst1
!v2:    lda ev2
        beq !v3+
        lda #$3b                 // attaque douce, longue extinction
        sta $d40c
        lda #$6b
        sta $d40d
        lda #$41
        sta $d40b
!v3:    lda ev3
        beq !fin+
        // melodie : degre au-dessus de l'accord (accords graves replies)
        lda mchord
        cmp #4
        bcc !+
        sbc #7                   // C=1
        clc
!:      adc ev3
        clc
        adc #6                   // -1 + 7 : jamais negatif
        tax
        lda gamme,x
        clc
        adc mkey
        adc #43
        ldx leadn
        stx leadp                // note precedente, pour l'echo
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
!fin:   rts
}

// a chaque image
modulations: {
        // ---- voix 1
        lda pwl
        sta $d402
        lda pwh
        and #7
        cmp #4
        bcc !+
        eor #7
!:      adc #4
        sta $d403                // largeur mouvante : basse plus ronde
        ldx inst1
        beq !v2+
        ldy age1
        inc age1
        bne !+
        dec age1
!:      dex
        bne !bat+
        cpy #0                   // basse : premiere image en bruit si charley
        bne !son+
        lda evh
        beq !son+
        lda #$d0
        sta $d401
        lda #$81
        sta $d404
        bne !v2+
!son:   lda fbasse
        sta $d400
        lda fbasse+1
        sta $d401
        lda #$41
        sta $d404
        bne !v2+
!bat:   cpy #12
        bcs !v2+
        tya
        adc rangbat-1,x          // C=0
        tay
        lda batf,y
        sta $d401
        lda batw,y
        sta $d404
!v2:    // ---- voix 2 : nappe en arpege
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
        lda gamme,x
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
        eor #15                  // aller-retour
!:      adc #3
        sta $d40a
        and #7
        adc #2
        sta $d411
        lda pwl
        eor #$80
        sta $d410
        // filtre : lente respiration, se referme sous la grosse caisse (effet de pompe)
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
        ldx battement
        sec
        sbc pompe,x
        sta $d416
        // ---- voix 3 : melodie
        lda inst3
        bne !+
        rts
!:      ldx age3
        cpx #72
        bcs !tenue+
        inc age3
        // echo a 3 pas (18 images) : la note precedente revient, plus faible a chaque fois
        txa
        beq !cour+               // debut : viser la note (glisse)
        cpx #18
        beq !e1+
        cpx #27
        beq !cour+
        cpx #36
        beq !e2+
        cpx #45
        beq !cour+
        cpx #60
        bne !tenue+
        lda leadw                // extinction finale, longue
        and #$fe
        sta $d412
        jmp !tenue+
!e1:    lda #$5a
        bne !e+
!e2:    lda #$3b
!e:     sta $d414
        ldx leadp
        bne !vise+
!cour:  ldx leadn
!vise:  lda freql,x
        sta fcible
        lda freqh,x
        sta fcible+1
        lda age3                 // echo : saut net, seul le debut d'une note glisse
        cmp #2
        bcc !tenue+
        lda fcible
        sta flead
        lda fcible+1
        sta flead+1
!tenue: // glisse courte : la moitie de l'ecart par image
        lda fcible
        sec
        sbc flead
        sta mt0
        lda fcible+1
        sbc flead+1
        sta mt1
        cmp #$80                 // /2 signe
        ror mt1
        ror mt0
        lda mt0
        ora mt1
        bne !+
        lda fcible               // arrive : pile sur la note
        sta flead
        lda fcible+1
        sta flead+1
!:      lda flead
        clc
        adc mt0
        sta flead
        lda flead+1
        adc mt1
        sta flead+1
        // vibrato leger (3 a 4 centiemes de demi-ton), seulement sur les notes tenues
        lda #0
        sta mt0
        lda age3
        cmp #24
        bcc !sort+
        lda image
        and #7
        tax
        ldy vibn,x
        beq !sort+
        lda flead+1
        lsr
        dey
        bne !+
        lsr
!:      sta mt0
        cpx #4
        bcs !moins+
!sort:  lda flead
        clc
        adc mt0
        sta $d40e
        lda flead+1
        adc #0
        sta $d40f
        rts
!moins: lda flead
        sec
        sbc mt0
        sta $d40e
        lda flead+1
        sbc #0
        sta $d40f
        rts
}

// ------------------------------------------------------------------ donnees
progs:  .byte 0,5,2,6,  0,3,5,4,  0,6,5,6,  0,2,6,3,  0,4,5,3,  5,6,0,0,  0,5,3,4,  0,0,5,6
gamme:  .fill 28, floor(i/7)*12 + List().add(0,2,3,5,7,8,10).get(mod(i,7))
bdeg:   .byte 0,7,4
basses: .byte 0,0,1,0, 0,0,1,0, 0,0,1,0, 0,0,1,2
        .byte 0,1,1,2, 0,1,1,2, 0,1,1,2, 0,1,3,2
        .byte 0,0,1,1, 0,2,0,1, 0,0,1,1, 0,3,0,2
        .byte 1,0,2,1, 0,1,2,0, 1,0,2,1, 0,1,2,3
arps:   .byte 1,0,0,1, 0,0,1,0, 0,1,0,0, 1,0,1,0
        .byte 1,0,1,0, 1,0,1,0, 1,0,1,0, 1,0,1,0
        .byte 1,0,0,0, 0,0,1,0, 0,0,1,0, 0,0,0,0
        .byte 1,0,1,1, 0,1,1,0, 1,0,1,1, 0,1,1,0
ordres: .byte 0,2,4,7, 0,4,7,2, 7,4,2,0, 0,7,2,4
rythmes: .byte %10010010,%10001000, %10001010,%00101000, %10100010,%10100000, %10000010,%10010010
        .byte %10010000,%10010100, %10101010,%10000000, %10000000,%10100010, %10010010,%01001010
forts:  .byte 1,3,5,8,5,3,8,10
ondes:  .byte $21,$41
vitarp: .byte 1,2,5,5             // images par note - 1 : 5 = une note par pas
vibn:   .byte 0,1,2,1,0,1,2,1
pompe:  .byte 0,6,12,20,28,36,44,50
adbat:  .byte $0a,$0a,$04         // grosse caisse, caisse claire, charley
srbat:  .byte $09,$0a,$05
rangbat: .byte 0,12,24
batf:   .byte $30,$18,$11,$0d,$0a,$08,$07,$06,$05,$05,$04,$04
        .byte $24,$18,$50,$48,$44,$40,$3e,$3c,$3a,$38,$38,$38
        .byte $e0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0,$d0
batw:   .byte $81,$41,$11,$11,$11,$11,$11,$11,$11,$11,$10,$10
        .byte $81,$41,$81,$81,$81,$81,$80,$80,$80,$80,$80,$80
        .byte $81,$81,$80,$80,$80,$80,$80,$80,$80,$80,$80,$80
.function note(n) { .return min(65535, round(16.3516*pow(2,n/12)*16777216/985248)) }
freql:  .fill 96, <note(i)
freqh:  .fill 96, >note(i)
