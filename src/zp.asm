// zero page ($02-$8F) and variables ($C300-)
.const ZPSTART=$02
.const ZPEND=$90
.pc = $02 "ZP" virtual
rnd:    .word 0
// signed multiply: m1 = SQ+(b+128), m2 = SQ+(128-b)
m1:     .word 0
m2:     .word 0
n1p:    .word 0
n2p:    .word 0
q1p:    .word 0          // reserved for the IRQ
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
frame:  .byte 0          // frame counter (IRQ)
seen:   .byte 0
time:   .byte 0          // tunnel phase
rot:    .byte 0
rot2:   .byte 0
rotspr: .byte 0
vtime:  .byte 0
vrot:   .byte 0
beat:   .byte 0          // 7 on every bass drum, then counts down
// shape
state:  .byte 0          // 0 pick, 1 points, 2 normalise, 3 ready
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
morph:  .byte 0          // 0 = idle, else progress 1..96
mlast:  .byte 0
mbar:   .byte 0
mslice: .byte 0
im0:    .byte 0
// IRQ / music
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
tun_seen: .byte 0        // last frame handled by the tunnel
fr:     .byte 0          // edge slope (8.8)
sl:     .byte 0
sh:     .byte 0
pt_step: .byte 0
nbp:    .byte 0
rot_off: .byte 0
ty:     .byte 0
lp:     .word 0
threshold: .byte 0
e1p:    .word 0          // scale
e2p:    .word 0
tp:     .word 0          // introduction text (cp is used by the fade)
.errorif * > ZPEND, "zero page full"

.const VARS=$c300
.pc = VARS "Variables" virtual
Tt:     .fill 256,0      // tunnel table (2 x 128)
LL:     .fill 128,0      // log of the radius
rcur:   .fill 128,0      // current radius (0..125)
rA:     .fill 128,0
rB:     .fill 128,0
rN:     .fill 128,0      // next shape
rD:     .fill 128,0      // rB-rA+128
Gl:     .fill 128,0
Gh:     .fill 128,0
px:     .fill 50,0
py:     .fill 50,0
ax:     .fill 40,0
by:     .fill 40,0
bz:     .fill 40,0
force:  .byte 0
// settings that depend on the video standard (50 or 60 Hz)
entries: .fill 8,0       // page 1 of the two fillers and of the two clearers
.errorif floor(entries/256) != floor((entries+7)/256), "indirect jmp crosses a page"
scale_out: .byte 0       // scale of the large shape, of the small one
scale_in: .byte 0
merid:  .byte 0          // 3D meridians - 1
nlist3: .byte 0          // 3D point list
sky:    .byte 0
klc:    .fill 64,0       // active list: radius index, angle
alc:    .fill 64,0
nlist:  .byte 0
plist:  .byte 0
listn:  .byte 0          // list currently loaded
drawn_at: .byte 0
bars:   .fill 64,0
pattern: .fill 32,0
barpat: .fill 32,0
arppat: .fill 16,0
arpseq: .fill 4,0
prog:   .fill 4,0
pal:    .fill 7,0        // current colours: 0-3 scene, 4-6 raster bars
pal_from: .fill 7,0      // cross-fade start
pal_to: .fill 7,0        // cross-fade end
trans:  .byte 0          // 0 idle, 1..4 cross-fade step
transt: .byte 0
rows_left: .byte 0       // colour RAM rows still to repaint
pal_faded: .fill 4,0
palnum: .byte 0
pal_step: .byte 0
fade:   .byte 0
fadeb:  .byte 0          // fade target
fadet:  .byte 0
next18: .byte 0
next16: .byte 0
color0: .byte 0
color1: .byte 0
color2: .byte 0
spron:  .byte 0
scene:  .byte 0
done:   .byte 0
bar0:   .byte 0
mode3d: .byte 0
is_pal: .byte 0
nshape: .byte 0
pm:     .byte 0          // parameters of the shape being computed
pk1:    .byte 0
pk2:    .byte 0
pk3:    .byte 0
am:     .byte 0          // parameters on display
ak1:    .byte 0
ak2:    .byte 0
ak3:    .byte 0
hud:    .byte 0
radii_ok: .byte 0
key:    .byte 0
xs:     .byte 0
half_char: .byte 0
bars_src: .byte 0
tex:    .byte 0
scale:  .byte 0
draw_frames: .byte 0     // frames per drawing (measured)
// music
mtick:  .byte 0
mstep:  .byte 0
mnext:  .byte 0
mbars:  .byte 0
mchord: .byte 0
mkey:   .byte 0
mlevel: .byte 0          // bits: 1 bass drum 2 bass 4 arpeggio 8 melody 16 snare 32 hi-hat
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
ftarget: .word 0
fbass:  .word 0
evh:    .byte 0
leadp:  .byte 0
arpv:   .byte 0
arpt:   .byte 0
filth:  .byte 0
sprx:   .fill 8,0        // stars: position / 2
sprf:   .fill 8,0
seed_copy: .word 0
VARSEND:
.errorif VARSEND > SEED, "variables too long"
.label seed0 = $02a7     // carries the seed across the variable clear
