// page zero ($02-$8F) et variables ($C300-)
.const ZPDEB=$02
.const ZPFIN=$90
.pc = $02 "ZP" virtual
rnd:    .word 0
// multiplication signee : m1 = SQ+(b+128), m2 = SQ+(128-b)
m1:     .word 0
m2:     .word 0
n1p:    .word 0
n2p:    .word 0
q1p:    .word 0          // reservee a l'IRQ
q2p:    .word 0
cp:     .word 0
p0:     .byte 0
p1:     .byte 0
p2:     .byte 0
ml:     .byte 0
mh:     .byte 0
mn:     .byte 0
t0:     .byte 0
t1:     .byte 0
t2:     .byte 0
t3:     .byte 0
x1:     .byte 0
yy1:    .byte 0
x2:     .byte 0
yy2:    .byte 0
ddx:    .byte 0
ddy:    .byte 0
err:    .byte 0
ei:     .byte 0
npt:    .byte 0
bufhi:  .byte 0
image:  .byte 0          // compteur d'images (IRQ)
vu:     .byte 0
temps:  .byte 0          // phase du tunnel
rot:    .byte 0
rot2:   .byte 0
rotspr: .byte 0
vtemps: .byte 0
vrot:   .byte 0
battement: .byte 0       // 7 a chaque grosse caisse, puis descend
// forme
etat:   .byte 0          // 0 tirer, 1 points, 2 normaliser, 3 pret
kk:     .byte 0
phl:    .byte 0
phh:    .byte 0
gmaxl:  .byte 0
gmaxh:  .byte 0
l1l:    .byte 0
l1h:    .byte 0
suml:   .byte 0
sumh:   .byte 0
rmin:   .byte 0
morph:  .byte 0          // 0 = repos, sinon avance 1..96
mdern:  .byte 0
mbar:   .byte 0
mslice: .byte 0
im0:    .byte 0
// IRQ / musique
it0:    .byte 0
it1:    .byte 0
it2:    .byte 0
mt0:    .byte 0
mt1:    .byte 0
mt2:    .byte 0
sp:     .word 0
ntube:  .byte 0
jring:  .byte 0
sj:     .byte 0
nit:    .byte 0
cs:     .byte 0
vum:    .byte 0          // derniere image traitee par le tunnel
fr:     .byte 0          // pente des aretes (8.8)
sl:     .byte 0
sh:     .byte 0
pas:    .byte 0
nbp:    .byte 0
rota:   .byte 0
ty:     .byte 0
lp:     .word 0
seuil:  .byte 0
e1p:    .word 0          // echelle
e2p:    .word 0
tp:     .word 0          // texte de l'introduction (cp sert au fondu)
.errorif * > ZPFIN, "page zero pleine"

.const VARS=$c300
.pc = VARS "Variables" virtual
Tt:     .fill 256,0      // table du tunnel (2 x 128)
LL:     .fill 128,0      // log du rayon
rcur:   .fill 128,0      // rayon courant (0..125)
rA:     .fill 128,0
rB:     .fill 128,0
rN:     .fill 128,0      // forme suivante
rD:     .fill 128,0      // rB-rA+128
Gl:     .fill 128,0
Gh:     .fill 128,0
px:     .fill 50,0
py:     .fill 50,0
ax:     .fill 40,0
by:     .fill 40,0
bz:     .fill 40,0
force:  .byte 0
// reglages selon la norme (50 ou 60 Hz)
entrees: .fill 8,0       // page 1 des deux remplisseurs et des deux effaceurs
.errorif floor(entrees/256) != floor((entrees+7)/256), "jmp indirect a cheval sur deux pages"
echext: .byte 0          // echelle de la grande figure, de la petite
echint: .byte 0
merid:  .byte 0          // meridiens de la 3D - 1
nlist3: .byte 0          // liste de points de la 3D
ciel:   .byte 0
klc:    .fill 64,0       // liste active : rang du rayon, angle
alc:    .fill 64,0
nlist:  .byte 0
plist:  .byte 0
listn:  .byte 0          // liste chargee
vud:    .byte 0
bars:   .fill 64,0
motif:  .fill 32,0
barpat: .fill 32,0
arppat: .fill 16,0
arpseq: .fill 4,0
prog:   .fill 4,0
pal:    .fill 7,0        // couleurs courantes : 0-3 decor, 4-6 barres
pald:   .fill 7,0        // depart du fondu enchaine
palc:   .fill 7,0        // arrivee
trans:  .byte 0          // 0 repos, 1..4 etape du fondu enchaine
transt: .byte 0
rangs:  .byte 0          // rangees de RAM couleur encore a repeindre
palf:   .fill 4,0
palnum: .byte 0
palpas: .byte 0
fade:   .byte 0
fadeb:  .byte 0          // but du fondu
fadet:  .byte 0
haut18: .byte 0
haut16: .byte 0
coul0:  .byte 0
coul1:  .byte 0
coul2:  .byte 0
spron:  .byte 0
partie: .byte 0
fini:   .byte 0
bar0:   .byte 0
mode3d: .byte 0
norme:  .byte 0
nfig:   .byte 0
pm:     .byte 0          // parametres de la forme en calcul
pk1:    .byte 0
pk2:    .byte 0
pk3:    .byte 0
am:     .byte 0          // parametres affiches
ak1:    .byte 0
ak2:    .byte 0
ak3:    .byte 0
hud:    .byte 0
rfait:  .byte 0
touche: .byte 0
xs:     .byte 0
moitie: .byte 0
barsrc: .byte 0
tex:    .byte 0
echelle: .byte 0
cadence: .byte 0         // images par dessin (mesure)
// musique
mtick:  .byte 0
mstep:  .byte 0
mnext:  .byte 0
mbars:  .byte 0
mchord: .byte 0
mkey:   .byte 0
mniv:   .byte 0          // bits : 1 caisse 2 basse 4 arpege 8 melodie 16 caisse claire 32 charley
ev1:    .byte 0
ev2:    .byte 0
ev3:    .byte 0
inst1:  .byte 0
inst3:  .byte 0
age1:   .byte 0
age3:   .byte 0
leadn:  .byte 0
leadw:  .byte 0
arpi:   .byte 0
pwl:    .byte 0
pwh:    .byte 0
filt:   .byte 0
nt:     .byte 0
flead:  .word 0
fcible: .word 0
fbasse: .word 0
evh:    .byte 0
leadp:  .byte 0
arpv:   .byte 0
arpt:   .byte 0
filth:  .byte 0
sprx:   .fill 8,0        // etoiles : position / 2
sprf:   .fill 8,0
graine0: .word 0
VARSFIN:
.errorif VARSFIN > GRAINE, "variables trop longues"
.label seed0 = $02a7     // passage de la graine avant la mise a zero
