; TARN RACE: a hovercraft race on a flat, turning track. For the Ultimate 64 at 64 MHz. Memory map and main loop.
;
; The whole screen, 320 x 200: 64 lines of sky (characters in multicolour, moved by $d016: nearly free), 112 lines of ground, where the CPU writes
; the colour of each pixel to $d021 (show.asm, the technique of the Upic format of Aleksi Eeben), 3 rows of text.
;
; $0400 11 rows of text, then variables   $0800 characters, then sound and items   $1000 program   $2700 tiles, 256 bytes each: 16 x 16, or the title; $3600 their colours and types
; $0200 and behind the variables: small parts of the program
; $3f00 small tables ($3fff must be 0: the VIC shows it between the characters)
; $4000 the ground: a page for 2 pixels side by side, 0 to 111 are the lines of picture A, 112 to 223 of B, 224 to 255 a column of a picture of the
; hovercraft. 144 pages to $cfff, 16 from $e000 on   $d000 the map, 64 x 64 tiles, under the I/O: $01 = $34 while we calculate   $f000 show, tables

COLUMNS = 160
FAST = $8f
TURBO = $d031
C64_RASTER = 115        ; of the first line of the ground
TEXT = $0400
CHARS = $0800
CHAR_BYTES = 1000
FIRST_CHARS = 16        ; bytes of them that boot.asm puts there: the line of BASIC is at their place
STRIP_AT = [$0940, $09c0, $0a00]  ; three sprites, between the characters that we use: the left edge of the panorama
STRIP_LINES = [3, 24, 35]       ; from this line of the sky on
REU = $df00             ; bank 0: the panorama, messages (page 8), rows of text (9), modes ($0a, $0c: OVER; $0e, $0f: scale),
                        ; cold ($10), load ($12), record ($14), enter ($16), the tiles ($28), use, rescue, line, arrive, result, words ($38, $3a ... $42), cup, standings, cup_words and their texts ($44, $46, $48, $4a),
                        ; whom_to_beat ($4c), lap ($4e), the book with names and records ($50, book.asm; $52: as it comes from the file), flash ($54), title ($56).
                        ; Bank 1: left edges. Bank 2: the tracks, 32 pages each, load.asm (page $19: the record, 3 bytes, and who has it, 8 letters). Bank 3: their small maps, 16 pages each
OVER_SIZE = 480
COLD_SIZE = 280         ; record.asm, load.asm, cold.asm: the 7 rows of the sky
WAY_MAX = 48            ; points of the way
CRAFTS = 8              ; 0 is the player, with two players 1 is the second one, the others are rivals
FLYING = 2
GETS = [10, 8, 6, 5, 4, 3, 2, 1]        ; points in the cup
ACTORS = CRAFTS + FLYING ; who has a place behind pos_x
TITLE_SIZE = title_end - SCENE
TITLE_PAGE = $56        ; in the REU
FLASH_PAGE = $54
LAP_PAGE = $4e
NAMES = $3e00 + COLD_SIZE       ; in the REU, arrive.asm: 10 names of 8 letters, for the tables
FETCH = $91
STASH = $90
GROUND_A = $4000
GROUND_B = $e000
MAP = $d000
PER_PIC = 2             ; frames for a picture
LINES_2 = LINES / 2       ; lines for each of two players
DARK = 2                ; the last lines of each view are black
SCALE = $3f10           ; how big a step is on each line: another table with two players
    .weak
DISK = 0                ; 1: for the disk (c64/disk): RUN/STOP with RESTORE loads its first screen
SHIFT = -47             ; cycles, 63 for 8 pixels to the right. In ue2emu 0.8.2: 140 (measured). For the real machine 187 less, the difference that was
                        ; measured with MELTWATER on an Ultimate 64-II, core 1.50; it looks right there with core 1.51 too
    .endweak
BLACK = 0               ; the numbers of our colours, tools/gen.py
WHITE = 1
RED = 2
AQUA = 3
VIOLET = 4
TEAL = 5
BLUE = 6
YELLOW = 7
ORANGE = 8
INK = 9
PINK = 10
ICE = 13
ICE2 = 14
SKY = 15
ROAD = 11
ROAD2 = 12

    .include "macros.asm"
    .cpu "6502i"        ; LAX is needed to be fast enough
    .include "../build/gen.inc"
TILES = TILE_PAGE * 256
SCENE = TILES - SCENE_SIZE
    .cerror TILES + TILES_SIZE != $3600
    .enc "race"
    .cdef "09", 0
    .cdef "  ", 10
    .cdef "AZ", 11
    .cdef "##", 48
    .cdef "..", 49
    .cdef "::", 50
    .cdef "//", 51
    .cdef "==", 52
    .cdef "--", 53
    .cdef "!!", 54
    .cdef "++", 55
    .enc "ascii"
    .cdef " ~", 32
    .include "book.asm"

page_of .function c     ; the page of a column
    .endf (c < 144 ? $40 + c : $e0 + c - 144)

    .virtual 2
line_a  .byte ?         ; of the interrupts
line_x  .byte ?
line_y  .byte ?
line_1  .byte ?
row     .byte ?
row_end .byte ?
target  .byte ?
steps   .byte ?
period  .byte ?
shown   .byte ?         ; 0 or 1: the picture on the screen
pending .byte ?         ; the other one is ready
due     .byte ?
ticks   .byte ?
frames  .byte ?
rate    .byte ?
ntsc    .byte ?
slips   .byte ?
buf_or  .byte ?         ; 0 or LINES: the picture we draw
ul      .byte ?         ; place in the tile, 1/16 texel
vl      .byte ?
mp      .word ?         ; in the map
tp      .word ?         ; the tile
rp      .word ?         ; ramp + "add" of this tile
pages   .word ?         ; tables of the types in this part of the map: tile, "add"
adds    .word ?
at_v    .byte ?         ; ground.asm: where the steps of v stand in the code
du      .word ?
dv      .word ?
wa      .word ?
wb      .word ?
res     .word ?         ; mul
fac     .byte ?
arg     .word ?
sn      .byte ?         ; sine and cosine without sign, 256 = 1
cs      .byte ?
sn_s    .byte ?         ; $80: negative
cs_s    .byte ?
ang     .word ?
li      .byte ?
group   .byte ?
acc     .byte ?
view_x  .word ?
view_y  .word ?
quad    .byte ?         ; for which directions "where" is made
ptr     .word ?
cnt     .byte ?
bw      .byte ?
bh      .byte ?
bc      .byte ?
seed    .word ?
; ---- the race
pos_x   .fill 3         ; 1/256, then 1/64 of a texel (16 bits)
pos_y   .fill 3
rival_pos .fill 6 * (ACTORS - 1)       ; the same of the rivals and two shots
speed   .word ?         ; high byte: 1/64 texel in a step
yaw     .word ?         ; where it looks, where it moves, where the camera looks. 0 = north, to the right
course  .word ?
look    .word ?
turn    .word ?
lift    .word ?         ; lines above the ground
lift_v  .word ?
boost   .byte ?
drift   .byte ?         ; 0, 1 right, $ff left
charge  .byte ?
surface .byte ?         ; 0 road, 1 snow, 2 water
state   .byte ?         ; 0 title (title.asm), 1 countdown, 2 race, 3 finish
timer   .byte ?
joy     .byte ?
lap     .byte ?
draft   .byte ?         ; how long it was close behind somebody, behind.asm
total   .fill 3         ; 1/100, seconds, minutes
laptime .fill 3
lapmsg  .byte ?
place   .byte ?         ; 1 to CRAFTS
wrong   .byte ?         ; steps in the wrong direction, in the water
wet     .byte ?
loose   .byte ?         ; steps until a drift ends with the stick in the middle
late    .byte ?         ; steps since the last point of the way was passed
hop_in  .byte ?         ; steps until it hops
held    .byte ?         ; steps since fire is pressed, 256 = 0
press   .byte ?         ; pressed just now
fired   .byte ?
use_old .byte ?
own_end                 ; from "speed" to here: what a player has. The second one: "other"
race_t  .fill 3         ; the time of the race, it goes on when we are at the finish
cleared_end
best    .fill 3         ; the record of the track, record.asm
sound   .byte ?         ; 0 nothing, 1 beep, 2 high beep, 3 boost, 4 hit
sound_t .byte ?
split   .byte ?         ; 1: two players
menu    .byte ?         ; what is chosen in the title: 1 for two players
stick   .byte ?         ; in the last step
track   .byte ?         ; 0 to TRACKS - 1
loaded  .byte ?         ; which one is in the memory, + 1
begin   .byte ?         ; set_mode: 0 to the title, 1 to the race, 2: the table; 3: the points of the cup are in it
cup     .byte ?         ; 0: a single race, 1 to TRACKS: which race of the cup, table.asm
saving  .byte ?         ; the book must be saved, flash.asm: 0 nothing to do
way_n   .byte ?         ; five numbers of the track, load.asm: points of the way,
fin_y   .byte ?         ; where one drives over the line: between these two
fin_y2  .byte ?
fin_x2  .byte ?         ; and left of this one,
ahead_n .byte ?         ; among so many points is the next one (advance.asm): the others cannot be left out
restore .byte ?         ; the key was pressed. $80: with RUN/STOP, title.asm
flip    .byte ?         ; 1: just now 0 is the second player, and 1 the first one
other   .fill own_end - speed   ; of the second player, two.asm
; ---- projection and drawing
who     .byte ?
off     .byte ?         ; of its place behind pos_x
delta   .fill 4         ; x, y: 1/64 texel
ahead   .word ?         ; the same, turned into the direction of look
aside   .word ?
sign    .byte ?
d_left  .word ?         ; picture of a hovercraft: left edge, width, lines, first line
d_wide  .byte ?
d_high  .byte ?
d_top   .byte ?
d_step  .word ?         ; 1/256 points of the original for one on the screen
d_at    .word ?
d_first .byte ?         ; first column of the original
d_flip  .byte ?
zp_end
    .endv
    .cerror zp_end > $100

    .virtual $0100         ; below the stack
rows    .fill 56        ; draw.asm
tint_l  .fill 16
tint_r  .fill 16
far_l   .fill IN_SIGHT      ; racers.asm: what can be seen: how far away, high byte 0: it is drawn,
far_h   .fill IN_SIGHT
side_l  .fill IN_SIGHT      ; how far to the side,
side_h  .fill IN_SIGHT
seen_who .fill IN_SIGHT     ; and what it is
    .cerror * > $01cc
    .endv
v_end = $05b8           ; behind the screen

    * = $0801
    .word _next, 2026
    .byte $9e
    .enc "none"
    .text format("%d", boot)
    .enc "race"
    .byte 0
_next .word 0

    .cerror * > CHARS + FIRST_CHARS
    * = CHARS + FIRST_CHARS
    .binary "../build/chars.bin", FIRST_CHARS
    .cerror * != CHARS + CHAR_BYTES
    .include "sound.asm"
    .include "items.asm"
    .include "arrivals.asm"
    .include "table.asm"
    .include "stage.asm"
    .include "keys.asm"
    .include "behind.asm"
    .include "size.asm"
first_end
    .cerror * > $1000, "too long", * - $1000
    * = $1000
main:
    jsr to_title
main_loop:
-   lda pending
    bne -
    jsr clock_start
    jsr steps_to_go
    sta cnt_steps
-   lda cnt_steps
    beq +
    dec cnt_steps
    jsr step
    jmp -
+   lda sky_lost
    beq +
    ldx #0
    stx sky_lost
    sta $01             ; $35
    sei
    jsr OVER + 3
    cli
    dec $01
+   lda shown
    eor #1
    beq +
    lda #LINES
+   sta buf_or
    jsr one_view
    lda split
    beq +
    jsr swap
    lda buf_or
    clc
    adc #LINES_2
    sta buf_or
    jsr one_view
    jsr swap
+
    jsr noises
    jsr clock_stop
    inc pics
    lda #1
    sta pending
    bne main_loop
one_view:
    jsr view
    jsr ground
    jsr big_text
    jsr racers
    jmp OVER + 9        ; hud
cnt_steps .byte 0

    .include "ground.asm"
    .include "race.asm"
    .include "rivals.asm"
    .include "racers.asm"
    .include "sparks.asm"
    .include "guide.asm"
    .include "bump.asm"
    .include "two.asm"
    .include "below.asm"
    .include "colours.asm"
    .include "small.asm"
    .include "divide.asm"
no_bad: .for i = 0, i < 8, i += 1
        .byte $18 | (C64_RASTER + i + 4) & 7
    .endfor
shapes  .byte %010, %011, %010, %010, %111      ; big_text: 1; the left point is bit 0
    .byte %111, %100, %111, %001, %111
    .byte %111, %100, %110, %100, %111
    .byte %101, %101, %111, %100, %100
    .byte %111, %001, %111, %100, %111
    .byte %111, %001, %111, %101, %111
    .byte %111, %100, %100, %010, %010
    .byte %111, %101, %111, %101, %111
    .byte %111, %001, %101, %101, %111      ; G
    .byte %111, %101, %101, %101, %111      ; O
    .byte %101, %000, %010, %000, %101      ; shot: a sight
    .byte %101, %010, %111, %010, %101      ; mine
    .byte %111, %101, %101, %101, %010      ; shield
    .byte %010, %101, %010, %101, %000      ; boost
low_end
    .virtual low_end    ; of all racers: 0 is the player, 1 the second one. cold.asm clears it
tables
nxt     .fill ACTORS    ; the next point of the way
round   .fill ACTORS    ; how often the last one was passed
r_yaw_l .fill ACTORS
r_yaw_h .fill ACTORS
r_speed_l .fill CRAFTS
r_speed_h .fill CRAFTS
key_l   .fill CRAFTS    ; how far they are: round * WAY_N + nxt, and the part between two points
key_h   .fill CRAFTS
item    .fill CRAFTS    ; items.asm: what each of them has
wait    .fill CRAFTS    ; the rivals keep it so long
spun    .fill CRAFTS    ; steps: it was hit
shield  .fill CRAFTS
rush    .fill CRAFTS    ; boost
above   .fill CRAFTS    ; above the ground
using   .fill 2         ; the players: wants to use the item
life    .fill FLYING     ; the shots are CRAFTS and CRAFTS + 1 in "offset", nxt, r_yaw
done    .fill CRAFTS    ; the place at the finish, 0: not there yet
home_n  .byte ?         ; how many are there
win_t   .fill 3         ; when the first one came
fresh   .byte ?         ; there was a new record for a lap
tables_end
    .cerror tables_end - tables > 255
obj_t   .fill OBJECTS   ; items.asm
points  .fill CRAFTS    ; in the cup, cup.asm. The title clears them
patience .byte ?        ; flash.asm
vars_end
    .cerror * > SCENE, "program too long", * - SCENE
    .endv
    .virtual SCENE      ; comes with the track, tools/scenery.py: data
obj_x   .fill OBJECTS + MOST            ; 4 texels: boxes and mines, then what stands beside the road
obj_y   .fill OBJECTS + MOST
scene_ends .fill KINDS - 4      ; where each kind of them ends
things_n .byte ?        ; how many things there are, with the racers and shots
scene_l .fill KINDS     ; where the pictures are
scene_h .fill KINDS
    .endv

    * = TILES
    .binary "../build/tiles.bin"
    .cerror * > $3600
    * = $3600
ramp
type_page = ramp + $100
type_add = ramp + $500
    .binary "../build/ramp.bin"       ; the types belong to the track: load.asm
times_l  = type_page + 224          ; the tables of three of the four parts of the map have 224 types: 32 bytes are free at each end. ground.asm
times_h  = type_page + 256 + 224
times_h16 = type_page + 768 + 224
times_16 = type_add + 224
    * = type_add + 256 + 224
pairs   .byte nxt - tables, round - tables, key_l - tables, key_h - tables, r_yaw_l - tables, r_yaw_h - tables, r_speed_l - tables, r_speed_h - tables     ; two.asm: "swap"
        .byte item - tables, wait - tables, spun - tables, shield - tables, rush - tables, above - tables, using - tables, done - tables
pairs_end
    .cerror * > type_add + 512
first_at = type_add + 768 + 224         ; size.asm
    * = $3f00
kind    .byte 0, 0, 0, 2, 0, 2, 0, 0, 0, 0, 0, 0, 0, 1, 1, 0      ; of a colour: road, snow, water
    .cerror * != SCALE
    .include "../build/scale.inc"
    .cerror * > $3fff
    * = $3fff
    .byte 0

    * = $4000           ; from here on: only until the race starts
craft_data
    .binary "../build/craft.bin"
    .include "boot.asm"
page_2_from             ; small places for the rest of the program
    .logical $0200
    .include "draw.asm"
    .include "steer.asm"
    .include "advance.asm"
sky_end:                ; of two interrupts in show.asm
    sta $ffff
    lda #40             ; not earlier: at 64 MHz the VIC would set it again in the same microsecond, and the next one came at once
-   sbc #1
    bcs -
    lda #1
    sta $d019
    pla
    sta $01
    pla
    rti
first_of .byte 0, LINES
second_of .byte 50, 60
page_2_end
    .cerror * > $0400, "too long", * - $0400
    .here
page_5_from
    .logical v_end
    .include "block.asm"
    .include "things.asm"
page_5_end
    .cerror * > TEXT + $3fd, "too long", * - TEXT - $3fd
    .here
high_from
    .logical $f000
    .include "show.asm"
OVER                    ; what is different with two players; mode.asm loads it from the REU
one .block
    .include "one.asm"
    .bend
    .cerror * > OVER + OVER_SIZE, "too long", * - OVER - OVER_SIZE
    .fill OVER + OVER_SIZE - *
high_end
    .cerror * > $fffa || * < $f000, "too long", * - $fffa
    .here
second_from
    .logical OVER
second .block
    .include "second.asm"
    .bend
    .cerror * > OVER + OVER_SIZE, "too long", * - OVER - OVER_SIZE
    .here
    .fill second_from + OVER_SIZE - *
cold_from
    .logical TEXT
    .include "cold.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
load_from
    .logical TEXT
    .include "load.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
record_from
    .logical TEXT
    .include "record.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
use_from
    .logical TEXT
    .include "use.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
rescue_from
    .logical TEXT
    .include "rescue.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
line_from
    .logical TEXT
    .include "line.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
arrive_from
    .logical TEXT
    .include "arrive.asm"
    .cerror * > TEXT + 512, "too long", * - TEXT - 512
arrive_size = * - TEXT
    .here
result_from
    .logical TEXT
    .include "result.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
words_from
    .logical TEXT
    .include "words.asm"
    .cerror * > TEXT + 512, "too long", * - TEXT - 512
words_size = * - TEXT
    .here
lap_from
    .logical TEXT
    .include "lap.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
flash_from
    .logical TEXT
    lda #$b5            ; as in arrive.asm: only this step in this picture
    sta sky_lost
    lda #0
    sta cnt_steps
flash .block
    .include "flash.asm"
    .bend
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
cup_from
    .logical TEXT
    .include "cup.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
standings_from
    .logical TEXT
    .include "standings.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
cup_words_from
    .logical TEXT
    .include "cup_words.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
whom_from
    .logical TEXT
    .include "whom_to_beat.asm"
    .cerror * > TEXT + COLD_SIZE, "too long", * - TEXT - COLD_SIZE
    .here
cup_data
    .include "cup_data.asm"
cup_data_size = * - cup_data
    .cerror cup_data_size > 512, "too long", cup_data_size - 512
enter_from
    .logical TEXT
    .include "enter.asm"
    .here
scale_2 .binary "../build/scale_2.bin"
tracks_data .binary "../build/tracks.bin"
scenes_data .binary "../build/scenes.bin"
    .cerror * > $d000, "too long", * - $d000
    .fill $d000 - *
title_from              ; also under the I/O: boot.asm brings it from here into the REU
    .logical SCENE
    .include "title.asm"
    .here
    .cerror * > $ee00, "too long", * - $ee00
