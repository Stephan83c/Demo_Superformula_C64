// ------------------------------------------------------------------ initialisations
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
!:      lda #60                  // au depart : un cercle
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
init_ecrans: {
        ldx #0
        txa
!:      .for (var p=0;p<4;p++) sta SCRP+p*256,x
        .for (var p=0;p<4;p++) sta SCRV+p*256,x
        .for (var p=0;p<4;p++) sta SCRT+p*256,x
        .for (var p=0;p<4;p++) sta $d800+p*256,x
        inx
        bne !-
        // grille 16 x 16 : code = colonne*16 + ligne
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
        // lignes de texte
        ldx #39
!:      lda t_hud,x
        sta SCRT+21*40,x
        lda t_bas,x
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
        jsr vide_tampons
        jsr pose_etoiles
        lda #4
        sta fade
        sta fadeb
        rts
}
vide_tampons: {
        lda #>BUFA
        sta bufhi
        jsr vide
        lda #>BUFB
        sta bufhi
}
// Efface le tampon de dessin : seulement les cases du cercle (rayon 55), 2 colonnes par page (X = 0 et 128).
// La page 0 ne sert qu'a la colonne 1, la page 7 qu'a la colonne 14.
vide:   lda bufhi
        cmp #>BUFB
        beq videb
        lda #0
        ldx #128
        jsr VIDEA
        ldx #0
        jmp (entrees+4)
videb:  lda #0
        ldx #128
        jsr VIDEB
        ldx #0
        jmp (entrees+6)
remplit: {
        lda bufhi
        cmp #>BUFA
        bne !b+
        ldx #128
        jsr FILLA
        ldx #0
        jmp (entrees)
!b:     ldx #128
        jsr FILLB
        ldx #0
        jmp (entrees+2)
}
// Fabrique au demarrage le remplisseur EOR (lda #0, puis eor adr,x / sta adr,x) et l'effaceur (sta adr,x) de chaque tampon
// En 60 Hz (13 % de temps en moins par image) le cercle est plus petit : rayon 48 au lieu de 55.
gen_fill: {
        lda #47
        sta echext
        lda #17
        sta echint
        lda #39
        sta merid
        lda #0
        sta nlist3
        sta t3
        lda norme
        bne !+
        lda #41
        sta echext
        lda #15
        sta echint
        lda #35
        sta merid
        lda #1
        sta nlist3
        ldx #7
!p:     lda haut60,x
        sta haut,x
        lda basp60,x
        sta basp,x
        dex
        bpl !p-
!:
        lda #<FILLA
        ldy #>FILLA
        ldx #>BUFA
        sec
        jsr fabrique
        lda #<FILLB
        ldy #>FILLB
        ldx #>BUFB
        sec
        jsr fabrique
        lda #<VIDEA
        ldy #>VIDEA
        ldx #>BUFA
        clc
        jsr fabrique
        lda #<VIDEB
        ldy #>VIDEB
        ldx #>BUFB
        clc
fabrique:                        // C = 1 : remplisseur
        sta cp
        sty cp+1
        stx t1
        lda #0
        ror
        sta t2
        ldx #0
!page:  cpx #1
        bne !+
        ldy t3                   // entree de la page 1
        lda cp
        sta entrees,y
        lda cp+1
        sta entrees+1,y
        iny
        iny
        sty t3
!:      cpx #7
        bne !+
        ldy #4                   // avant la page 7 : cpx #128 / bne +1 / rts
!r:     lda fin,y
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
        jsr ecr
        lda #0
        jsr ecr
!:      lda haut,x
        sta t0
!l:     bit t2
        bpl !+
        lda #$5d
        jsr adr
!:      lda #$9d
        jsr adr
        inc t0
        lda t0
        cmp basp,x
        bne !l-
        inc t1
        inx
        cpx #8
        bne !page-
        lda #$60
        bne ecr
adr:    jsr ecr
        lda t0
        jsr ecr
        lda t1
ecr:    ldy #0
        sta (cp),y
        inc cp
        bne !+
        inc cp+1
!:      rts
fin:    .byte $e0,$80,$d0,$01,$60
haut:   .byte 38,19,11,9,9,11,19,38
basp:   .byte 91,110,118,120,120,118,110,91
haut60: .byte 64,28,18,15,15,18,28,64
basp60: .byte 65,101,111,114,114,111,101,65
}
.const LFILL=2*(53+91+107+111)
.errorif FILLA+LFILL*6+8*2+6 > FILLB, "remplisseurs"
.errorif FILLB+LFILL*6+8*2+6 > VARS, "remplisseurs"
.errorif VIDEA+LFILL*3+6 > VIDEB, "effaceurs"
.errorif VIDEB+LFILL*3+6 > $fffa, "effaceurs"

// ------------------------------------------------------------------ interruptions
irq_init: {
        lda #<irq_a
        sta $fffe
        lda #>irq_a
        sta $ffff
        lda #<rien
        sta $fffa
        sta $fffc
        lda #>rien
        sta $fffb
        sta $fffd
        lda #$08
        sta haut16
        lda #D018I
        sta haut18
        lda #0
        sta tex
        lda #<t_defile
        sta sp
        lda #>t_defile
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
rien:   rti

// Ligne 211 : la rangee 20 est vide, on y passe a l'ecran texte
irq_a:  pha
        txa
        pha
        tya
        pha
        lda #0
        ldx #212
!:      cpx $d012
        bne !-
        .fill 23, NOP            // ecrire dans la bordure : $D018 change en pleine ligne laisse un pixel parasite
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

// Ligne 225 : barres dans les lettres du defilement, puis decor de l'image suivante, sprites, musique
irq_b:  pha
        txa
        pha
        tya
        pha
        cld
        lda image
        lsr
        and #31
        tay
        ldx #226
        // Pendant la ligne N, couleur de la ligne N+1 ecrite dans la bordure (cycles 57-63) : les 7 cycles
        // d'incertitude de l'attente restent invisibles. Lignes 227 et 235 : badlines, le VIC fait l'attente.
        .for (var n=226;n<=242;n++) {
!w:             cpx $d012
                bne !w-
                .if (n==226) {
                        lda xs   // 38 colonnes + defilement fin (ligne vide de la petite police)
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
        jsr defile
        lda battement
        beq !+
        dec battement
!:      lda norme                // 0 = 60 Hz : un appel sur six saute, meme tempo
        bne !+
        dec nt
        bpl !+
        lda #5
        sta nt
        bne !s+
!:      jsr mus_joue
!s:     // decor de l'image suivante, une fois la ligne 250 passee (ou deja en haut de l'image suivante)
!:      bit $d011
        bmi !+
        lda $d012
        cmp #243
        bcc !+
        cmp #251
        bcc !-
!:      lda haut18
        sta $d018
        lda haut16
        sta $d016
        lda coul0
        sta $d021
        lda coul1
        sta $d022
        lda coul2
        sta $d023
        lda #211
        sta $d012
        lda #<irq_a
        sta $fffe
        lda #>irq_a
        sta $ffff
        lda #1
        sta $d019
        inc image
        jsr sprites
        lda #$7f                 // barre d'espace
        sta $dc00
        lda $dc01
        and #$10
        bne !+
        lda touche
        bne !k+
        lda #1
        sta touche
        bne !k+
!:      lda #0
        ldx touche
        cpx #2
        bne !k+
        sta touche
!k:     pla
        tay
        pla
        tax
        pla
        rti

// ------------------------------------------------------------------ defilement (2 lignes)
defile: {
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
        lda moitie
        beq !neuf+
        ldy car: #0
        iny
        lda #0
        sta moitie
        beq !pose+
!neuf:  ldy #0
        lda (sp),y
        cmp #$ff
        bne !+
        lda #<t_defile
        sta sp
        lda #>t_defile
        sta sp+1
        lda (sp),y
!:      inc sp
        bne !+
        inc sp+1
!:      tax
        ldy grosmap,x
        sty car
        inc moitie
!pose:  sty SCRT+22*40+39
        iny
        iny
        sty SCRT+23*40+39
        rts
}

// ------------------------------------------------------------------ ciel : 8 petits groupes d'etoiles en sprites,
// une bande de 20 lignes chacun, trois vitesses (parallaxe), derriere les figures ; etoiles fixes qui scintillent.
.const NET=44
sprites: {
        lda spron
        beq !+
        lda fade                 // le ciel s'eteint avec le decor
        beq !oui+
        lda #0
!:      sta $d015
        rts
!oui:   lda ciel                 // 4 sprites par image, a tour de role
        eor #1
        sta ciel
        ora #6
        tax
!b:     lda sprf,x
        clc
        adc vitet,x
        sta sprf,x
        lda sprx,x
        adc #0
        cmp #174                 // 348 pixels : sorti a droite
        bcc !+
        lda #0
!:      sta sprx,x
        asl
        sta it0
        lda it1                  // bit 8
        ora bitsp,x
        bcs !+
        eor bitsp,x
!:      sta it1
        lda sprf,x
        asl                      // demi-pixel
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
        // une etoile fixe change d'eclat a chaque image
        ldx scint: #0
        dex
        bpl !+
        ldx #NET-1
!:      stx scint
        txa
        clc
        adc image
        lsr
        and #7
        tay
        lda eclat,y
        ldy mode3d
        bne !+
        ora #8
!:      ldy etl,x
        sty !a+ +1
        ldy eth,x
        sty !a+ +2
!a:     sta $d800
        rts
}
vitet:  .byte 60,180,100,240,60,140,220,80
bitsp:  .byte 1,2,4,8,16,32,64,128
eclat:  .byte 6,6,4,3,1,3,4,6
// hors de la grille 16 x 16 (colonnes 12 a 27)
.var etc_ = List()
.for (var i=0;i<NET;i++) {
  .var c = mod(i*7+floor(i/3)*5,24)
  .eval etc_.add((c<12 ? c : c+16) + 40*mod(i*11+3,20))
}
etl:    .fill NET, <($d800+etc_.get(i))
eth:    .fill NET, >($d800+etc_.get(i))
// Pose les etoiles fixes dans l'ecran 16 x 16 : codes 1, 17, 14, 30 du jeu dessine, coins jamais touches par les figures
pose_etoiles: {
        ldx #NET-1
!:      lda etl,x
        sta cp
        lda eth,x
        sec
        sbc #>($d800-SCRV)
        sta cp+1
        txa
        and #3
        tay
        lda codet,y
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
        lda coulet,x
        sta $d027,x
        lda departs,x
        sta sprx,x
        txa
        asl
        tay
        lda hautet,x
        sta $d001,y
        dex
        bpl !-
        lda #$ff
        sta $d01b                // derriere les figures
        rts
codet:  .byte 1,17,14,30
coulet: .byte 11,14,12,1,6,12,15,11
departs: .byte 20,130,75,160,45,100,10,145
hautet: .fill 8, 51+i*19
}

// ------------------------------------------------------------------ couleurs et fondus
// pal -> palf (assombri fade fois) -> registres
registres: {
        ldx #3
!c:     lda pal,x
        ldy fade
        beq !f+
!:      sty t0
        tay
        lda sombre,y
        ldy t0
        dey
        bne !-
!f:     sta palf,x
        dex
        bpl !c-
        lda palf
        sta coul0
        ldx palf+1
        ldy palf+2
        lda partie
        cmp #1
        bne !+
        ldx palf+2               // formes pleines : la teinte vive pour la grande figure
        ldy palf+1
!:      stx coul1
        sty coul2
        rts
}
// repeint la rangee X (0-19) de la RAM couleur ; X conserve
rangee: {
        stx t0
        lda rang40,x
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
        ldy rangcol,x
        lda palf,y
        jmp !rem+
!mc:    lda palf+3
        ora #8
!rem:   ldy #39
!:      sta (cp),y
        dey
        bpl !-
        ldx t0
        rts
}
applique: {
        jsr registres
        ldx #19
!:      jsr rangee
        dex
        bpl !-
        lda #0
        sta rangs
        rts
}
// Fondu enchaine d'une palette a l'autre : 4 etapes de 6 images. La RAM couleur est repeinte par 4 rangees a la fois
// pour ne pas casser la cadence.
enchaine: {
        lda rangs
        beq !etape+
        lda partie               // formes et 3D : repeint par echange, dans le temps libre
        bne !fin+
peindre: ldy #4
        sty t1
!r:     ldx rangs
        dex
        jsr rangee
        stx rangs
        txa
        beq !fin+
        dec t1
        bne !r-
!fin:   rts
!etape: lda trans
        beq !fin-
        lda image
        sec
        sbc transt
        cmp #6
        bcc !fin-
        lda image
        sta transt
        ldx #6
!c:     lda pald,x
        asl
        asl
        asl
        asl
        ora palc,x
        tay
        lda trans
        cmp #4
        beq !but+
        cpx #3
        beq !mc+
        cmp #2
        bcc !un+
        beq !deux+
        lda mel3,y
        jmp !mis+
!un:    lda mel1,y
        jmp !mis+
!deux:  lda mel2,y
        jmp !mis+
!mc:    cmp #2
        bcc !un+
        beq !deux+
        lda mel3m,y
        jmp !mis+
!un:    lda mel1m,y
        jmp !mis+
!deux:  lda mel2m,y
        jmp !mis+
!but:   lda palc,x
!mis:   sta pal,x
        dex
        bpl !c-
        inc trans
        lda trans
        cmp #5
        bne !+
        lda #0
        sta trans
!:      jsr registres
        lda #20
        sta rangs
        jmp barres
}
rangcol: .byte 1,1,1,1,1,2,2,3,3,3,3,3,3,2,2,1,1,1,1,1

// un cran de fondu toutes les 5 images au plus
fondu: {
        lda fade
        cmp fadeb
        beq !fin+
        lda image
        sec
        sbc fadet
        cmp #5
        bcc !fin+
        lda image
        sta fadet
        lda fade
        cmp fadeb
        bcc !plus+
        dec fade
        jmp applique
!plus:  inc fade
        jmp applique
!fin:   rts
}

// Palette suivante : pas impair tire au demarrage, donc les 32 palettes passent toutes avant de revenir.
// palette_nette : tout de suite ; palette_douce : par le fondu enchaine.
palette_nette: {
        jsr tirer_palette
        ldx #6
!:      lda palc,x
        sta pal,x
        dex
        bpl !-
        lda #0
        sta trans
        sta rangs
        jmp barres
}
palette_douce: {
        ldx #6
!:      lda pal,x
        sta pald,x
        dex
        bpl !-
        lda #1
        sta trans
        lda image
        sta transt
}
tirer_palette: {
        lda palpas
        bne !+
        jsr alea
        sta palnum
        jsr alea
        and #$0e
        ora #$09                 // 9, 11, 13 ou 15
        sta palpas
!:      clc
        adc palnum
        and #31
        sta palnum
        tax
        lda #0
        sta palc
        lda palA,x
        sta palc+1
        lda palB,x
        sta palc+2
        lda palC,x
        sta palc+3
        txa                      // barres du defilement : une autre palette
        eor #21
        tax
        lda palA,x
        sta palc+4
        lda palB,x
        sta palc+5
        lda palC,x
        sta palc+6
        rts
}
// degrade symetrique sur 16 lignes, 4 fois
barres: {
        lda pal+4
        ldy #0
        jsr bande
        lda pal+5
        ldy #2
        jsr bande
        lda pal+6
        ldy #4
        jsr bande
        lda #1
        ldy #6
        jsr bande
        ldx #0
!:      lda bars,x
        sta bars+16,x
        sta bars+32,x
        sta bars+48,x
        inx
        cpx #16
        bne !-
        rts
bande:  sta bars,y
        sta bars+1,y
        pha
        tya
        eor #14                  // symetrique : 14-y
        tay
        pla
        sta bars,y
        sta bars+1,y
        rts
}

// ------------------------------------------------------------------ afficheur : parametres de la figure
maj_hud: {
        lda hud
        bne !+
        rts
!:      lda #0
        sta hud
        lda am
        ldx #2
        jsr deux
        lda ak1
        ldx #9
        jsr demi
        lda ak2
        ldx #19
        jsr demi
        lda ak3
        ldx #29
        jsr demi
        lda nfig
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
demi:   pha
        lsr
        jsr deux
        pla
        lsr
        lda #$30
        bcc !+
        lda #$35
!:      sta SCRT+21*40+3,x
        rts
deux:   ldy #$2f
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
hex_graine: {
        lda GRAINE+1
        ldx #0
        jsr oct
        lda GRAINE
        ldx #2
oct:    pha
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
// nom du tableau (X = 0, 14, 28)
nom_partie: {
        ldy #0
!:      lda t_noms,x
        sta SCRT+24*40+26,y
        inx
        iny
        cpy #14
        bne !-
        rts
}
//             0         1         2         3
//             0123456789012345678901234567890123456789
t_hud:  .text "M=00  N1=00.0   N2=00.0   N3=00.0       "
.errorif t_hud+40 != *, "hud"
t_bas:  .text "SEED 0000     SHAPE 000                 "
.errorif t_bas+40 != *, "bas"
t_noms: .text "        TUNNEL        SHAPES SUPERSHAPE 3D"
.errorif t_noms+42 != *, "noms"
t_defile:
        .text "      SUPERFORMULA !   ONE SINGLE EQUATION, MILLIONS OF SHAPES...   "
        .text "STARS, FLOWERS, CRYSTALS, SEASHELLS: EVERYTHING IS COMPUTED LIVE BY THE 6510 AT 1 MHZ.   "
        .text "EVERY TIME YOU START THE DEMO, A NEW SEED PICKS THE SHAPES, THE COLOURS, THE ORDER OF THE SCENES AND EVEN THE MUSIC: "
        .text "YOU WILL NEVER SEE THE SAME SHOW TWICE.   "
        .text "SUPERFORMULA BY JOHAN GIELIS, 2003.   PRESS SPACE FOR THE NEXT SCENE.   "
        .text "CODE AND MUSIC: STEPHAN, WITH THE HELP OF CLAUDE.   CHRISTMAS 2026.   GREETINGS TO ALL C64 FANS !          "
        .byte $ff
