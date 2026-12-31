; TARN RACE for a plain C64, 1 MHz, seen from above. Memory map and main loop.
;
; $0200 what each racer has   $0801 program   $c800 packed tracks (at the start at $8000, boot moves them)
; $4000, $4400 two screens for the ground   $4800 its 256 characters   $5000 what a track has besides (build/track.inc)   $5400 the screen of the panel (2 rows)
; $5800 letters   $5c00 sprites   $7500 texts of the title   $8000 the map, 128 x 128 characters; or the title: $8000 screen, $a000 bitmap   $c000 tables
; The packed parts of the title lie in the holes behind the panel, the letters and the sprites (packed.asm), those of people.asm at $0400 and in three more holes
; $fe40 who plays here, the best laps (people.asm)
; A texel of the world (1024 x 1024) is a point of the screen. Places: 1/64 texel in 16 bits, for us 1/256 of that below them.

SCREEN_A = $4000
SCREEN_B = $4400
CHARS = $4800
TABLES = $5000
PANEL = $5400
LETTERS = $5800
SPRITES = $5c00
MAP = $8000
BOOK = $fe40             ; 162 bytes
CRAFTS = 8              ; 0 is the player
ACTORS = 10             ; 8 our shot, 9 one of the rivals
ROWS = 23               ; of the ground
COLS = 40
VIEW_TOP = 76           ; the first line of the ground that is seen
VIEW_W = 304            ; points of the ground that are seen
VIEW_H = 171
FIRST_BLOCK = (SPRITES & $3fff) / 64
STEPS_MOST = 3
TRACKS = 4
TURNING = 0              ; 1: the race on the map that turns (spin/main.asm), which shares some of these files
RING    = 0              ; 1 (and TURNING = 1): the race in 3D for a plain C64 (ring/main.asm), so does it
    .weak
MEASURE = 0             ; 1: how long the parts of a picture take (tools/timing.py)
DISK    = 0             ; 1: for the disk (../disk): names and records go there, RUN/STOP with RESTORE loads its first screen
    .endweak

    .if DISK
    .include "../build/disk/names.inc"      ; PART_FIRST, PART_NAMES, LINK_PART
link    = zp_end
    .endif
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
    .cdef "++", 44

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
; ---- what stays from race to race
ntsc    .byte ?
seen    .byte ?         ; the timer against the raster: show.asm
track   .byte ?         ; 0 to 3
cup     .byte ?         ; 0: a single race, else the number of the race
level   .byte ?         ; so much faster are the rivals than at the start (slower: negative), table.asm
points  .fill CRAFTS
; ---- the picture. What the interrupt takes over when "ready" is set
ready   .byte ?
next_x  .fill CRAFTS
next_y  .fill CRAFTS
next_p  .fill CRAFTS
next_c  .fill CRAFTS
next_msb .byte ?
next_d011 .byte ?
next_d016 .byte ?
next_d018 .byte ?
next_new .byte ?        ; another screen: the spots of the colour RAM change
make_x  .fill CRAFTS    ; the same for the picture that is being made
make_y  .fill CRAFTS
make_p  .fill CRAFTS
make_c  .fill CRAFTS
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
cam_x   .word ?         ; the texel in the corner of the view
cam_y   .word ?
off_x   .word ?         ; the camera looks ahead: 1/256 points
off_y   .word ?
; ---- the race
zp_race
joy     .byte ?
fired   .byte ?
press   .byte ?
upped   .byte ?         ; the stick was up in the last step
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
pull    .byte ?         ; half of how much it turns towards the way by itself, signed: race.asm
lap     .byte ?
lapmsg  .byte ?
place   .byte ?
total   .fill 3         ; 1/100, seconds, minutes
laptime .fill 3
lastlap .fill 3
sound   .byte ?
sound_t .byte ?
clock   .word ?         ; steps since GO, also behind the finish
zp_race_end
best    .fill 3
dx      .byte ?
dy      .byte ?
lead    .byte ?
parity  .byte ?
seed    .word ?
said    .byte ?         ; the message in the panel
bar     .byte ?         ; the length of the drift bar there
zp_end
    .endv
    .cerror zp_end > $100

    .virtual $0200
px_f    .byte ?         ; only for us
py_f    .byte ?
yaw_l   .byte ?
spd_l   .byte ?
px_l    .fill ACTORS
px_h    .fill ACTORS
py_l    .fill ACTORS
py_h    .fill ACTORS
yaw_h   .fill ACTORS
nxt     .fill ACTORS    ; the next point of the way
vx_l    .fill ACTORS    ; the step of a rival, 1/64 texel
vx_h    .fill ACTORS
vy_l    .fill ACTORS
vy_h    .fill ACTORS
spd_h   .fill CRAFTS
round   .fill CRAFTS
key_l   .fill CRAFTS    ; how far they are: points passed; the part between two points
key_h   .fill CRAFTS
spun    .fill CRAFTS
rush    .fill CRAFTS
shield  .fill CRAFTS
item    .fill CRAFTS    ; 0 nothing, 1 a shot, 2 a mine, 3 a shield, 4 a boost
wait    .fill CRAFTS    ; until a rival uses it
before  .fill CRAFTS    ; it was in front of us when we came to the finish
life    .fill 2         ; of the shots, steps
goal    .fill 2         ; whom they follow, $ff: nobody
owner   .fill 2
box_t   .fill BOXES     ; steps / 16 until it is there again
mine_on .fill MINES
mine_n  .byte ?
racers_end
mine_x  .fill MINES     ; character of the map
mine_y  .fill MINES
under   .fill 4 * MINES ; what was there before
spot_there .fill 32
spots_lo .fill 2 * SPOTS_MOST   ; what is not in the colour of the kerb, on screen A and B: where it is in the colour RAM,
spots_hi .fill 2 * SPOTS_MOST
spots_1 .fill 2 * SPOTS_MOST    ; 40 when its upper row is in the panel, else 0,
spots_c .fill 2 * SPOTS_MOST    ; and the colour
spots_k .fill 2         ; how many
home_l  .fill CRAFTS    ; when each came to the finish (clock); $ff..: not yet
home_h  .fill CRAFTS
    .cerror * > $0400
    .endv
    .cerror racers_end - px_f > 255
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
    jsr boot
    lda #1
    sta seed
restart:
    ldx #$ff
    txs
    jsr people_in
    jsr P_BEFORE
    jsr title           ; -> track, cup
again:
    ldx #$ff
    txs
    jsr load_track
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
    jsr noises
    lda #1
    sta ready
    jmp main
_steps .byte 0

stop_key:               ; RESTORE: with RUN/STOP back to the title
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #$7f
    sta $dc00
    lda $dc01
    bmi +
    .if DISK
    jmp to_first
    .else
    sei
    lda #<$fec1         ; with the ROMs a RESTORE goes through $0318, and there are variables of the race: an rti for it. The key bounces, a second one comes at once
    sta $0318
    lda #>$fec1
    sta $0319
    lda #$37            ; from the cartridge: to its first screen, cart.asm
    sta $01
    lda #0              ; Magic Desk: bank 0, on
    sta $d01a
    sta $de00
    lda $8009           ; "TA", behind the CBM80 of the cartridge
    cmp #$54
    bne _title
    lda $800a
    cmp #$41
    bne _title
    jmp ($8000)
_title:
    lda #$35
    sta $01
    jmp restart
    .endif
+   pla
    sta $01
    pla
disk_rti
    rti
    .if DISK
to_first:
    sei
    lda #0
    sta $d01a
    sta $d015
    sta $d418
    sta $d020
    lda #$0b
    sta $d011
    lda #PART_FIRST
    .include "../disk/stub.asm"
    .include "../disk/wake.asm"
    .include "../disk/link.asm"
    .include "../disk/put.asm"
    .endif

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
gap_late .byte 0      ; of the interrupt behind the panel
    .endif

    .include "show.asm"
    .include "picture.asm"
    .include "numbers.asm"
    .include "race.asm"
    .include "finish.asm"
    .include "rest.asm"
    .include "rivals.asm"
    .include "items.asm"
    .include "sound.asm"
    .include "panel.asm"
    .include "load.asm"
    .include "title.asm"
    .include "table.asm"
    .include "../build/track.inc"
packed_low
    .include "packed.asm"
