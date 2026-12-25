// ------------------------------------------------------------------ tables
.const LG=48
.function clip(v,lo,hi) { .return max(lo,min(hi,v)) }
.function log2(v) { .return log(v)/log(2) }
#import "police.asm"
k1_choice: .byte 1,1,2,2,3,4,5,6,8,10,12,14,16,20,30,40   // n1 = 0.5 .. 20
invk1:   .byte 255
         .fill 40, min(255,round(128/(i+1)))
row40:  .fill 25, <(40*i)
.align $100
SQ:     .fill 512, floor((i-256)*(i-256)/512+0.5) > 127 ? 127 : floor((i-256)*(i-256)/512+0.5)
SQ64:   .fill 512, 64+(floor((i-256)*(i-256)/512+0.5) > 127 ? 127 : floor((i-256)*(i-256)/512+0.5))
.function lcos(i) { .return i>=256 ? 3840 : min(3840, round(-256*log2(cos(i/256*PI/2)))) }
.function lsin(i) { .return i==0 ? 3840 : min(3840, round(-256*log2(sin(i/256*PI/2)))) }
lcosl:  .fill 256, <lcos(i)
lcosh:  .fill 256, >lcos(i)
lsinl:  .fill 256, <lsin(i)
lsinh:  .fill 256, >lsin(i)
corr:   .fill 256, min(255,round(256*log2(1+pow(2,-i*8/256))))
exp_tab: .fill 256, round(125*pow(2,-i/256))
cosb:   .fill 320, 128+round(127*cos(i*2*PI/256))
sinb:   .fill 256, 128+round(127*sin(i*2*PI/256))
.function tilt(i) { .return 0.32+0.62*sin(i*2*PI/256) }
sinT:   .fill 256, round(127*sin(tilt(i)))                // signed: goes into SetMul
cosT:   .fill 256, 128+round(127*cos(tilt(i)))
tanT:   .fill 256, round(127*tan(tilt(i))/1.5)
.var kph = List().add(-28,-23,-17,-11,-6,0,6,11,17,23,28)
tanph:  .fill 11, 128+round(127*max(-4,min(4,tan(kph.get(i)*2*PI/128)))/4)
logr:   .fill 128, i<16 ? mod(round(-LG*log2(16/125))+2560,256) : mod(round(-LG*log2(i/125))+2560,256)
ease:   .fill 96, round(127*(0.5-0.5*cos(i/95*PI)))
mcl:    .fill 64, mod(floor(i/4),2)*128
mch:    .fill 64, floor(i/8)
hcl:    .fill 128, mod(floor(i/8),2)*128
hch:    .fill 128, floor(i/16)
hbit:   .fill 128, mod(i,8)==7 ? 3 : 192>>mod(i,8)      // dots 2 pixels wide
invmx:  .fill 128, i<53 ? 125 : floor(53*125/i)
darker: .byte 0,15,9,14,6,11,0,10,9,0,8,0,11,5,6,12
// 32 palettes from dark to light (black background); the 3rd colour goes to multicolour colour RAM: 0 to 7
palA:   .byte 6,2,9,6,11,2,6,4,9,11,6,2,9,6,11,4,2,9,6,11,9,2,6,4,9,2,11,4,6,11,8,6
palB:   .byte 14,10,5,4,12,8,5,10,14,13,8,4,8,14,5,14,14,10,13,8,4,5,10,5,12,15,14,8,12,10,13,3
palC:   .byte 3,7,7,3,1,7,3,7,3,1,7,3,7,1,7,1,3,1,1,3,3,7,7,3,3,1,7,1,7,1,1,1

// Cross-fade: mix[step][from*16+to] = C64 colour closest to the 1/4, 1/2, 3/4 mix
.var rgb = List().add($000000,$ffffff,$68372b,$70a4b2,$6f3d86,$588d43,$352879,$b8c76f,$6f4f25,$433900,$9a6759,$444444,$6c6c6c,$9ad284,$6c5eb5,$959595)
.function comp(c,k) { .return mod(floor(rgb.get(c)/pow(256,k)),256) }
.function nearest(a,b,t,n) {
  .var m=0
  .var md=1000000
  .for (var c=0;c<n;c++) {
    .var d=0
    .for (var k=0;k<3;k++) {
      .var e=comp(a,k)*(1-t)+comp(b,k)*t-comp(c,k)
      .eval d=d+e*e*(k==1?2:1)
    }
    .if (d<md) {
      .eval md=d
      .eval m=c
    }
  }
  .return m
}
.pc = CHARP "Tunnel charset"
.var bay = List().add(0,8,2,10, 12,4,14,6, 3,11,1,9, 15,7,13,5)
.for (var c=0;c<256;c++) {
  .var ph = mod(c,128)/128*6            // 0..6: colours 0 1 2 3 2 1
  .for (var y=0;y<8;y++) {
    .var o=0
    .for (var x=0;x<4;x++) {
      .var v = ph+(bay.get(mod(y,4)*4+x)+0.5)/16-0.5
      .var n = mod(floor(v)+6,6)
      .var k = n>3 ? 6-n : n
      .eval o = o*4+k
    }
    .byte c==0 ? 0 : o
  }
}
.pc = $4800 "Font"
.import binary "police.bin"
.pc = SPR "Sprites"
// 4 groups of small stars
.var star_dots = List().add(List().add(2,3, 17,14), List().add(11,8), List().add(5,16, 20,4), List().add(8,10, 9,9, 9,11, 10,10, 9,10, 21,1))
.for (var s=0;s<4;s++) {
  .for (var y=0;y<21;y++) .for (var b=0;b<3;b++) {
    .var o=0
    .for (var k=0;k<star_dots.get(s).size();k+=2)
      .if (star_dots.get(s).get(k+1)==y && floor(star_dots.get(s).get(k)/8)==b) .eval o=o|(128>>mod(star_dots.get(s).get(k),8))
    .byte o
  }
  .byte 0
}
// Tunnel: for each cell, value = f(distance) + log(radius(angle)) + time
.pc = $7000 "Unrolled tunnel"
tunnel:
.for (var r=0;r<20;r++) .for (var c=0;c<40;c++) {
  .var dx=c-19.5
  .var dy=r-9.5
  .var a=mod(round(atan2(dy,dx)/(2*PI)*128)+128,128)
  .var d=sqrt(dx*dx+dy*dy)
  .var v=mod(round(48*log2(d)+5*d)+1024,256)
        lda Tt+a,x
        adc #v
        sta SCRP+r*40+c
}
        rts

// ------------------------------------------------------------------ shape tables
.align $100
CA1l:   .fill 256, <floor(i*i/4)                         // a*b = CA1[a+b] - CA2[a-b] on 16 bits
CA1h:   .fill 256, >floor(i*i/4)
CA2l:   .fill 256, <floor((i<128?i:256-i)*(i<128?i:256-i)/4)
CA2h:   .fill 256, >floor((i<128?i:256-i)*(i<128?i:256-i)/4)
inverse: .fill 64, i<2 ? 0 : (i<16 ? round(256/i) : round(2048/i))
.align $100
mix1:   .fill 256, nearest(floor(i/16),mod(i,16),0.25,16)
mix2:   .fill 256, nearest(floor(i/16),mod(i,16),0.5,16)
mix3:   .fill 256, nearest(floor(i/16),mod(i,16),0.75,16)
mix1m:  .fill 128, nearest(floor(i/16),mod(i,16),0.25,8)      // 3rd colour: 0 to 7 only
mix2m:  .fill 128, nearest(floor(i/16),mod(i,16),0.5,8)
mix3m:  .fill 128, nearest(floor(i/16),mod(i,16),0.75,8)

// Points of a shape with m branches: always on the tips and in the hollows
.var per_branch = List().add(0,0,16,12,8,8,6,6,4,4,4,4,4) // points per branch
list_len: .byte 51,47                                     // 0 and 1: 3D at 50 and 60 Hz
        .fill 11, (i+2)*per_branch.get(i+2)
list_step: .byte 1,1,2,2,2,2,3,3,2,2,2,2,2                // inner shape: one point out of 2 or 3
.var ak = List()
.var aa = List()
.for (var m=0;m<13;m++) {
  .eval ak.add(*)
  .if (m<2) {
    .fill 40-4*m, mod(round(128*i/(40-4*m)),128)
    .fill 11, mod(kph.get(i)+128,128)
  } else .if (m>=2) .fill m*per_branch.get(m), mod(round(128*i/(m*per_branch.get(m))),128)
  .eval aa.add(*)
  .if (m<2) {
    .fill 51-4*m, mod(round(256*i/(40-4*m)),256)
  } else .if (m>=2) .fill m*per_branch.get(m), mod(round(256*i/(m*per_branch.get(m))),256)
}
lkl:    .fill 13, <ak.get(i)
lkh:    .fill 13, >ak.get(i)
lal:    .fill 13, <aa.get(i)
lah:    .fill 13, >aa.get(i)
// Tunnel: Tt = LL + time, unrolled (the carry only shifts by one unit)
update_table: clc
        .for (var i=0;i<128;i++) {
        lda LL+i
        adc time
        sta Tt+i
        sta Tt+128+i
        }
        rts
.errorif * > FILLA, "shape tables too long"
