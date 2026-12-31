; TARN RACE for a plain C64, 1 MHz, no REU: the way is always up on the screen, the island turns under us. Memory map and main loop.
; Driving, rivals, items and sounds are those of the race seen from above (src/), so are the title and the table; the rest is here.
;
; $0200 variables; while something is loaded: the loader (cart.asm)   $0400 sine and so on, what a track has   $0800 tables of the edges   $2080 program
; $4000, $4400 two screens for the map (rows 0 to 15; $4280 to $43f7 is free)   $4680 what stays, page_of   $4800 characters of the map   $5000 letters and the small map
; $5400 sprites   $68c0 program   $7000 the screen of the panel (rows 16 to 23), program around it   $8300 the map: a page for each of its 128 rows, to $feff
; Outside of a race the cartridge brings the title and the table to $c000, names and records (../src/people.asm) to $9000 and the picture of the title to $8000.
; The race runs with $01 = $34, because the map lies under the I/O too; the interrupts switch that on for themselves.

TURNING = 1
RING    = 0             ; ring/main.asm
    .weak
DISK    = 0             ; 1: for the disk (../disk): all parts and the names come from there
    .endweak
SCREEN_A = $4000
SCREEN_B = $4400
CHARS   = $4800
LETTERS = $5000
SPRITES = $5400
PANEL   = $7000
PANEL_ROW = 17
MAP_ROWS = 16
CRAFTS  = 8             ; 0 is the player
ACTORS  = 10            ; 8 our shot, 9 one of the rivals
TRACKS  = 4
FIRST_BLOCK = (SPRITES & $3fff) / 64
STEPS_MOST = 4
MAP     = $8000         ; outside of a race: the title
BOOK    = $8e00         ; there: who plays, the best laps; in a race they are at
BOOK_AWAY = SCREEN_A + $280
BOOK_SIZE = 162
SMALL_X = 15            ; the points on the small map: + 256
SMALL_Y = 190
PANEL_18 = ((PANEL & $3fff) >> 6) | ((LETTERS & $3fff) >> 10)
ROAD_COLOUR = 11        ; 00, 01, 10, 11: the same everywhere
SNOW_COLOUR = 1
SEA_COLOUR = 6
KERB_COLOUR = 2

    .include "../src/macros.asm"
    .if DISK
    .include "../build/disk/names.inc"      ; PART_FIRST, PART_SPIN, PART_NAMES, LINK_PART
    .endif
    .include "../build/spin/consts.inc"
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
wd      .word ?
ptr     .word ?
ptr_2   .word ?
cnt     .byte ?
who     .byte ?
m1l     .word ?         ; mul_y: pointers into the tables of squares
m1h     .word ?
m2l     .word ?
m2h     .word ?
; ---- what stays from race to race
ntsc    .byte ?
track   .byte ?         ; 0 to 3
cup     .byte ?         ; 0: a single race, else the number of the race
level   .byte ?         ; so much faster are the rivals than at the start (slower: negative), table.asm
seed    .word ?
; ---- the picture
ready   .byte ?         ; the next one waits for the interrupt
age     .byte ?         ; how many frames the one that is shown has been seen
pace    .byte ?         ; so many frames for each picture, at least
missed  .byte ?         ; frames that came too late
frames  .word ?
pictures .word ?
steps   .byte ?
ran     .byte ?         ; so many of them were made: things.asm
fifth   .byte ?
turn_of .byte ?         ; what the panel shows next
look    .byte ?         ; the direction of the picture, 256 = a full turn, 0 = north
angle   .byte ?         ; 0 = east
view    .word ?         ; where the picture should look to
make_d016 .byte ?
make_d011 .byte ?
draw_to .byte ?         ; the upper half of the address of the screen
page_to .byte ?
what    .byte ?         ; view.asm
near_row .word ?
at_u    .byte ?         ; the entry of the left upper corner, so to speak: less than all
at_v    .byte ?
row     .byte ?
last_v  .byte ?
ready_at .byte ?         ; EARLY or EARLY_60
pause   .byte ?         ; the row before which something else is to do
acc_u   .word ?
acc_v   .word ?
by_u    .word ?
by_v    .word ?
offset_u .byte ?
offset_v .byte ?
turned_by .byte ?
sin_a   .byte ?         ; sine and cosine of the angle, 127 = 1; and how much is left of them in the direction in which we see less (76)
cos_a   .byte ?
lsin_a  .byte ?
lcos_a  .byte ?
both_u  .byte ?         ; the places of two columns on both sides together
both_v  .byte ?
fine_x = acc_u          ; anchor comes behind turned
fine_y = acc_u + 1
near_x = acc_v
near_y = acc_v + 1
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
said    .byte ?         ; the message in the panel
bar     .byte ?         ; the length of the drift bar there
by_cos  .fill 8         ; things.asm: pointers into the tables of squares, for the angle of the picture
by_sin  .fill 8
by_low_cos .fill 8
by_low_sin .fill 8
cos_sign .byte ?
sin_sign .byte ?
pointers .fill 2 * MANY ; view.asm: only while a picture is drawn. Before that, the same bytes:
    .if DISK
loaded  .byte ?         ; the last part, the picture of the title apart
    .endif
zp_end
    .endv
    .cerror zp_end > $100, "zero page"
    .virtual pointers
far_x   .byte ?
far_y   .byte ?
sign_x  .byte ?
sign_y  .byte ?
sum_x   .word ?
sum_y   .word ?
    .endv
LOADER_ZP = pointers    ; and while something is loaded: cart.asm
link    = pointers      ; ../disk/link.asm, for names and records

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
vx2_l   .fill CRAFTS    ; two of them
vx2_h   .fill CRAFTS
vy2_l   .fill CRAFTS
vy2_h   .fill CRAFTS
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
spot_there .fill BOXES
next_x  .fill CRAFTS    ; the sprites of the picture that is ready
next_y  .fill CRAFTS
next_c  .fill CRAFTS
next_msb .byte ?
next_d011 .byte ?
next_d016 .byte ?
next_d018 .byte ?
now_x   .fill CRAFTS    ; of the one that is shown
now_y   .fill CRAFTS
now_msb .byte ?
now_d011 .byte ?
now_d016 .byte ?
now_d018 .byte ?
dot_x   .fill CRAFTS    ; on the small map
dot_y   .fill CRAFTS
row_u   .fill MAP_ROWS  ; view.asm
row_v   .fill MAP_ROWS
row_near_lo .fill MAP_ROWS
row_near_hi .fill MAP_ROWS
    .cerror * > $0400
    .endv
    .cerror racers_end - px_f > 255
sort_h  = next_x        ; the table: what counts most, then this, then this; who is first, second ...
sort_m  = next_y
sort_l  = next_c
order   = now_x

* = $0400
    .include "../src/tables.asm"
way_x   .fill 48        ; from here on what belongs to a track: spin/data.py
way_y   .fill 48
spot_x  .fill BOXES
spot_y  .fill BOXES
box_under .fill 4 * BOXES
start_x .fill CRAFTS
start_y .fill CRAFTS
way_n   .byte ?
ahead_n .byte ?
fin_y   .byte ?
fin_x2  .byte ?
track_end
    .cerror * > TABLES, "too much before the tables"

* = TABLES
    .binary "../build/spin/tables.bin"
    .cerror * != TABLES_END

start:                  ; the cartridge has put all of the program into the memory. x = its first bank
    .if !DISK
    stx home_bank+1
    .endif
    sei
    cld
    ldx #$ff
    txs
    lda #$35
    sta $01
    lda #$0b
    sta $d011
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d01a
    sta $d015
    sta $d020
    sta BOOK            ; nothing is there yet
    tax
-   sta $02,x
    inx
    cpx #$fe
    bne -
    ldx #24             ; the SID
-   sta $d400,x
    dex
    bpl -
    lda #$ff
    sta $dc02
    inc seed
    lda #0
    sta $dc03
    lda #$3f
    sta $dd02
    lda #2              ; the VIC sees $4000 to $7fff
    sta $dd00
    .if DISK
    lda #((SCREEN_A & $3fff) >> 6) | ((LETTERS & $3fff) >> 10)  ; "loading", build.py has put it there
    sta $d018
    lda #$1b
    sta $d011
    .endif
    lda #>SQ_L          ; the upper halves never change
    sta m1l+1
    lda #>SQ_H
    sta m1h+1
    lda #>SQ2_L
    sta m2l+1
    lda #>SQ2_H
    sta m2h+1
    .if DISK
    jsr stop_ready
    .else
    lda #<stop_key
    sta $fffa
    lda #>stop_key
    sta $fffb
    .endif
    lda #EARLY
    sta ready_at
-   lda $d011           ; how many lines? the last one has $37 or $06 in the lower byte
    bpl -
-   lda $d012
-   cmp $d012
    beq -
    cmp $d012
    bcc --
    cmp #$20
    bcs +
    inc ntsc
    lda #EARLY_60
    sta ready_at
+
restart:
    ldx #$ff
    txs
    lda #LOAD_PICTURE
    jsr load
    .if DISK
    lda loaded          ; still there after a race
    cmp #LOAD_MENU
    beq +
    .endif
    lda #LOAD_MENU
    jsr load
+   jsr P_BEFORE
    jsr title           ; -> track, cup
again:
    ldx #$ff
    txs
    ldx #BOOK_SIZE      ; the map comes: to the rows of the screen that no race uses. Now they are seen, but black
-   lda BOOK - 1,x
    sta BOOK_AWAY - 1,x
    lda #0
    sta $d800 + BOOK_AWAY - SCREEN_A - 1,x
    dex
    bne -
    lda track
    clc
    adc #LOAD_TRACK
    jsr load
    jsr begin_race
    jsr start_show
main:                   ; a picture has as many steps as frames went by
    sei
    lda missed
    ldx #0
    stx missed
    cli
    clc
    adc pace
    cmp #STEPS_MOST + 1
    bcc +
    lda #STEPS_MOST
+   sta steps
_step:
    lda ntsc            ; 60 frames, 50 steps
    beq +
    dec fifth
    bpl +
    lda #5
    sta fifth
    bne _done           ; always
+   jsr step
    inc ran
_done:
    dec steps
    bne _step
    jsr moves
    jsr camera
stepped:
-   lda ready           ; the one before is still not seen: the other screen is not free
    bne -
    jsr other_screen
    jsr sprites_on
    jsr dots
drawing:
    jsr draw            ; it says "ready" itself
drawn:
    inc $01
    jsr hud
    jsr noises
    dec $01
    jmp main

results:                ; the race is over: the table comes from the cartridge
    jsr rest
    ldx #$ff
    txs
    sei
    lda #$35
    sta $01
    lda #$0b
    sta $d011
    lda #0
    sta $d01a
    sta $d015
    jsr silence
    ldx #CRAFTS - 1     ; the loader needs their place
-   lda key_l,x
    sta kept,x
    lda key_h,x
    sta kept + CRAFTS,x
    lda before,x
    sta kept + 2 * CRAFTS,x
    dex
    bpl -
    ldx #BOOK_SIZE
-   lda BOOK_AWAY - 1,x
    sta BOOK - 1,x
    dex
    bne -
    lda #LOAD_MENU
    jsr load
    ldx #CRAFTS - 1
-   lda kept,x
    sta key_l,x
    lda kept + CRAFTS,x
    sta key_h,x
    lda kept + 2 * CRAFTS,x
    sta before,x
    dex
    bpl -
    jmp table_on

    .if DISK
load:                   ; a = the number of a part (../disk). No interrupts; $01 = $35
    cmp #LOAD_PICTURE
    beq +
    sta loaded
+   clc
    adc #PART_SPIN
    jsr disk_load
stop_ready:
    lda #<stop_key
    sta $fffa
    lda #>stop_key
    sta $fffb
    rts
    .include "../disk/stub.asm"
    .else
load:                   ; a = the number of a part (cart.asm). No interrupts; comes back with $01 = $35
    jsr rom_on
home_bank:
    ldx #0
    stx $de00
    jmp $8009
    .endif

stop_key:               ; RESTORE: with RUN/STOP back to the start of the cartridge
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
    lda #0
    sta $d01a
    sta $d015
    sta $d418
    lda #$0b
    sta $d011
    lda #PART_FIRST
    jmp disk_load
    .else
    jsr rom_on
    stx $d01a
    stx $d031           ; 1 MHz
-   stx $de00           ; bank 0; until it is there
    lda $8004
    cmp #$c3
    bne -
    jmp ($8000)
    .endif
+   lda #$ff
    sta $dc00
    pla
    sta $01
    pla
disk_rti
    rti

    .if !DISK
rom_on:                 ; the ROMs, x = 0, a stays. A RESTORE goes through $0318 then, and there are variables of the race: first an rti for it. The key bounces, a second one comes at once
    sei
    ldx #<$fec1
    stx $0318
    ldx #>$fec1
    stx $0319
    ldx #$37
    stx $01
    ldx #0
    rts
    .endif

    .include "show.asm"
    .include "view.asm"
    .include "things.asm"
    .include "../src/rest.asm"
    .include "../build/spin/angles.inc"
kinds   .byte KINDS_OF
program_1
    .cerror * > SQ, "the first part of the program is too long"
* = $3800
SQ  .binary "../build/spin/squares.bin"
    .cerror * > SCREEN_A

* = SCREEN_B + MAP_ROWS * 40    ; the rows that are never seen
page_of .fill 256 + MANY        ; the page of each row of the world: from the track
points  .fill CRAFTS
kept    .fill 3 * CRAFTS
home_l  .fill CRAFTS            ; when each came to the finish (clock); $ff..: not yet
home_h  .fill CRAFTS
    .cerror * > SCREEN_B + $3f8

* = CHARS
    .binary "../build/spin/chars.bin"
* = LETTERS
    .binary "../build/font.bin"
    .cerror * != LETTERS + 8 * SMALL_AT
small_map .fill 8 * SMALL * SMALL
    .cerror * > SPRITES
* = SPRITES
    .binary "../build/sprites.bin"
B_POINT = (* - SPRITES) / 64
    .byte %10100000, 0, 0, %10100000, 0, 0, %10100000, 0, 0
    .fill 55, 0
    .include "../build/spin/classes.inc"
row_code
    #make_row
turn_edges:             ; view.asm: a = where the pictures of the edges begin in their tables
    .for k = 0, k < MANY, k += 1
    sta row_code + ONE * k + 23
    .endfor
    rts
    .include "../src/items.asm"
    .if DISK
    .include "../disk/wake.asm"
    .include "../disk/link.asm"
    .endif
program_2
    .cerror * > PANEL + (PANEL_ROW - 1) * 40, "the second part of the program is too long"
* = PANEL + $400
    .include "../src/numbers.asm"
    .include "../src/sound.asm"
    .include "../src/race.asm"
    .include "../src/rivals.asm"
    .include "../src/finish.asm"
    .include "panel.asm"
program_3
    .cerror * > MAP_AT, "the third part of the program is too long"

* = MAP + $4000
menu
    .include "../src/title.asm"
    .include "../src/table.asm"
    .align $100
about   .binary "../build/about.bin"
menu_end
    .cerror * > menu + 4096
