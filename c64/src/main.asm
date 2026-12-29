; TARN RACE for a plain C64, 1 MHz, seen from above. Memory map and main loop.
;
; $0200 what each racer has   $0334 variables   $0801 program   $4000, $4400 two screens for the ground   $4800 its 256 characters   $5000 letters
; $5400 the screen of the panel (2 rows)   $5800 sprites   $8000 the map, 128 x 128 characters   $c000 tables
; A texel of the world (1024 x 1024) is a point of the screen. Places: 1/64 texel in 16 bits, and 1/256 of that below them.

SCREEN_A = $4000
SCREEN_B = $4400
CHARS = $4800
LETTERS = $5000
PANEL = $5400
SPRITES = $5800
MAP = $8000
CRAFTS = 8              ; 0 is the player
ROWS = 23               ; of the ground
COLS = 40
VIEW_TOP = 76           ; the first line of the ground that is seen
VIEW_W = 304            ; points of the ground that are seen
VIEW_H = 175
FIRST_BLOCK = (SPRITES & $3fff) / 64
STEPS_MOST = 3
    .weak
MEASURE = 0             ; 1: how long the parts of a picture take (tools/timing.py)
    .endweak

    .include "macros.asm"
    .enc "race"
    .cdef "09", 0
    .cdef "  ", 10
    .cdef "AZ", 11
    .cdef "::", 37
    .cdef "..", 38
    .cdef "//", 39
    .cdef "!!", 40
    .cdef "--", 41
    .cdef "##", 42
    .cdef "__", 43

    .virtual 2
wa      .word ?
wb      .word ?
wc      .word ?
ptr     .word ?
cnt     .byte ?
who     .byte ?
m1l     .word ?         ; mul: pointers into the tables of squares
m1h     .word ?
m2l     .word ?
m2h     .word ?
; ---- the picture. What the interrupt takes over when "ready" is set
ready   .byte ?
next_x  .fill CRAFTS
next_y  .fill CRAFTS
next_p  .fill CRAFTS
next_msb .byte ?
next_d011 .byte ?
next_d016 .byte ?
next_d018 .byte ?
next_new .byte ?        ; another screen: the spots of the colour RAM change
make_x  .fill CRAFTS    ; the same for the picture that is being made
make_y  .fill CRAFTS
make_p  .fill CRAFTS
make_msb .byte ?
make_d011 .byte ?
make_d016 .byte ?
make_d018 .byte ?
make_new .byte ?
; ---- what is shown
now_p   .fill CRAFTS
now_d011 .byte ?
now_d016 .byte ?
now_d018 .byte ?
front   .byte ?         ; 0: screen A, 1: B
at_x    .byte ?         ; the character of the map in its corner
at_y    .byte ?
dirty   .byte ?         ; the map has changed
missed  .byte ?         ; frames that had no new picture
frames  .byte ?
spot    .word ?
skip    .byte ?
ntsc    .byte ?
cam_x   .word ?         ; the texel in the corner of the view
cam_y   .word ?
off_x   .word ?         ; the camera looks ahead: 1/256 points
off_y   .word ?
; ---- the race
joy     .byte ?
fired   .byte ?
press   .byte ?
state   .byte ?         ; 1 countdown, 2 race, 3 finish
timer   .byte ?
speed   .word ?         ; high byte: 1/64 texel in a step
yaw     .word ?         ; where it looks, where it moves. 0 = north, to the right
course  .word ?
turn    .word ?
lift    .word ?         ; above the ground
lift_v  .word ?
boost   .byte ?
drift   .byte ?         ; 0, 1 right, $ff left
charge  .byte ?
loose   .byte ?
surface .byte ?
tile    .byte ?
hop_in  .byte ?
wrong   .byte ?
wet     .byte ?
late    .byte ?
lap     .byte ?
lapmsg  .byte ?
place   .byte ?
total   .fill 3         ; 1/100, seconds, minutes
laptime .fill 3
best    .fill 3
lastlap .fill 3
race_end
dx      .byte ?
dy      .byte ?
lead    .byte ?
parity  .byte ?
seed    .word ?
sound   .byte ?
sound_t .byte ?
said    .byte ?         ; the message in the panel
bar     .byte ?         ; the length of the drift bar there
zp_end
    .endv
    .cerror zp_end > $100

    .virtual $0200
px_f    .fill CRAFTS
px_l    .fill CRAFTS
px_h    .fill CRAFTS
py_f    .fill CRAFTS
py_l    .fill CRAFTS
py_h    .fill CRAFTS
yaw_l   .fill CRAFTS
yaw_h   .fill CRAFTS
spd_l   .fill CRAFTS
spd_h   .fill CRAFTS
nxt     .fill CRAFTS    ; the next point of the way
round   .fill CRAFTS
key_l   .fill CRAFTS    ; how far they are: points passed; the part between two points
key_h   .fill CRAFTS
spun    .fill CRAFTS
rush    .fill CRAFTS
done    .fill CRAFTS
vx_l    .fill CRAFTS    ; the step of a rival, 1/64 texel
vx_h    .fill CRAFTS
vy_l    .fill CRAFTS
vy_h    .fill CRAFTS
home_n  .byte ?
racers_end
spots_lo .fill 2 * SPOTS_MOST   ; what is not in the colour of the kerb, on screen A and B: where it is in the colour RAM,
spots_hi .fill 2 * SPOTS_MOST
spots_1 .fill 2 * SPOTS_MOST    ; 40 when its upper row is in the panel, else 0,
spots_c .fill 2 * SPOTS_MOST    ; and the colour
spots_k .fill 2         ; how many
    .cerror * > $0800
    .endv
SPOTS_MOST = 12

    * = $0801
    .word _next, 2026
    .byte $9e
    .enc "none"
    .text format("%d", start)
    .enc "race"
    .byte 0
_next .word 0

start:
    sei
    cld
    ldx #$ff
    txs
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #$35
    sta $01
    lda #<nothing
    sta $fffa
    lda #>nothing
    sta $fffb
    ldx #0
    txa
-   sta $02,x
    sta $0200,x
    sta $0300,x
    sta $0400,x
    inx
    cpx #$fe
    bne -
_pal lda $d012          ; PAL or NTSC: the low byte of the last line, 55 or 5 to 6
-   cmp $d012
    beq -
    bmi _pal
    cmp #$20
    lda #0
    rol
    eor #1
    sta ntsc
    lda #1
    sta seed
    jsr make_tables
    jsr begin_race
    jsr start_show
main:                   ; a picture is a step. It can be one picture in front: one with a new ground takes longer than one without
    sei
    lda missed
    ldx #0
    stx missed
    cli
    cmp #STEPS_MOST
    bcc +
    lda #STEPS_MOST - 1
+   sta _steps
    inc _steps
    #mark 0
-   jsr step
    dec _steps
    bne -
    #mark 1
    jsr camera
    jsr sprites_on
    #mark 2
    jsr picture
    #mark 3
    jsr hud
    #mark 4
-   lda ready
    bne -
    jsr hand_over
    lda #1
    sta ready
    jmp main
_steps .byte 0

    .if MEASURE
marked:                 ; x = 0: the timer starts, else the time since the last mark; the longest and the sum stay
    php
    pha
    lda #0
    sta $dd0e
    txa
    bne +
    lda _steps_of
    cmp #2
    bcc _start
    inc longs
    bne _start
    inc longs+1
_start:
    inc pictures
    bne _go
    inc pictures+1
    jmp _go
+   dex
    sec
    lda #$ff
    sbc $dd04
    sta wa
    lda #$ff
    sbc $dd05
    sta wa+1
    clc
    lda sums_0,x
    adc wa
    sta sums_0,x
    lda sums_1,x
    adc wa+1
    sta sums_1,x
    bcc +
    inc sums_2,x
+   lda wa
    cmp most_l,x
    lda wa+1
    sbc most_h,x
    bcc _go
    lda wa
    sta most_l,x
    lda wa+1
    sta most_h,x
_go lda #$ff
    sta $dd04
    sta $dd05
    lda #$11
    sta $dd0e
    pla
    plp
    rts
_steps_of = main._steps
longs   .word 0
pictures .word 0
sums_0  .fill 4, 0
sums_1  .fill 4, 0
sums_2  .fill 4, 0
most_l  .fill 4, 0
most_h  .fill 4, 0
    .endif

    .include "show.asm"
    .include "picture.asm"
    .include "numbers.asm"
    .include "race.asm"
    .include "rivals.asm"
    .include "panel.asm"
    .include "../build/track.inc"
kinds   .binary "../build/kinds.bin"
program_end
    .cerror * > SCREEN_A, "program too long"

    * = CHARS
    .binary "../build/chars.bin"
    * = LETTERS
    .binary "../build/font.bin"
    * = SPRITES
    .binary "../build/sprites.bin"
sprites_end
    .cerror * > $7fff
    * = MAP
    .binary "../build/map.bin"
