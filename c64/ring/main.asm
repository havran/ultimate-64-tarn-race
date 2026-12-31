; TARN RACE in 3D for a plain C64, 1 MHz, no REU: the race for the Ultimate 64 (../../src) with a ground of characters. Memory map and main loop.
; Driving, rivals, items and sounds are those of the two races from above (../src/), so are the title and the table; with RING = 1 they have the numbers of the 3D race. The rest is here.
; The ground ("ring map": rings.py, ringcode.asm) is the work of the consultant: 180 directions around the camera, 2 degrees each = 8 points of the screen; the program of each row stands in the cartridge.
;
; $0200 variables; while something is loaded: the loader (../spin/cart.asm)   $0400 sine and so on   $0800 the drawing   $1000 maps and tables of the drawing   $6340 what stays outside of a race too
; $6800 more of the drawing, kerbs   $7c00 interrupts   $8000 program (under the cartridge and BASIC)   $c000 four screens, variables between them   $d000 characters of the ground, $d800 free   $e000 sky and letters   $e800 sprites
; Outside of a race the title is at $8000, names and records at $9000, the menus at $c000, their screen at $4000, the letters at $5000.
; The race runs with $01 = $35; only the drawing needs the cartridge ($37). The interrupts work with both.

TURNING = 1
RING    = 1
MATRIX  = $c000         ; the sky, most of the ground, the three rows of text
SPRITES = $e800
CRAFTS  = 8             ; 0 is the player
ACTORS  = 10            ; 8 our shot, 9 one of the rivals
TRACKS  = 4
STEPS_MOST = 12         ; so many steps can wait, after that the race goes slower than the clock
SCREEN_A = $4000        ; outside of a race
LETTERS = $5000
MAP     = $8000
BOOK    = $8e00         ; there: who plays, the best laps; in a race they are at
BOOK_AWAY = $6340
BOOK_SIZE = 162
MENU_AT = $c000
FIRST_BLOCK = (SPRITES & $3fff) / 64
LAST_BLOCK = 254

    .include "../src/macros.asm"
    .include "../build/ring/consts.inc"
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

    .virtual 2          ; not kept while the ground is drawn: $02 to $1a, $30 to $81
wa      .word ?
wb      .word ?
wc      .word ?
wd      .word ?
ptr     .word ?
ptr_2   .word ?
cnt     .byte ?
who     .byte ?
quad    .byte ?         ; things.asm
la      .word ?
lb      .word ?
    .cerror * > $1b
    .endv
REG_A   = $1b           ; irq.asm
REG_X   = $1c
EV      = $1d
REG_Y   = $1e
camx    = $20           ; for the drawing: the place of the camera, 1/32 texel
camy    = $22
qa      = $24           ; the direction in the middle of the picture, in its first and in its second frame, quarters of a degree
qb      = $26
    .virtual $28
m1l     .word ?         ; mul_y: pointers into the tables of squares
m1h     .word ?
m2l     .word ?
m2h     .word ?
    .endv
    .virtual $40        ; things.asm, view.asm
order   .fill 9         ; the nearest first
seen_n  .byte ?
slot    .byte ?
at_i    .byte ?         ; how far, 1/64 of a doubled distance
at_q    .word ?
rel     .word ?
swing   .word ?
last_pic .byte ?
view_mask .byte ?
cam_x   .word ?         ; 1/64 texel
cam_y   .word ?
make_x  .byte ?         ; the set of sprites that is made: 8 * the set + sprite
make_s  .byte ?
make_n  .byte ?
make_bit .byte ?
msb_a   .byte ?
msb_b   .byte ?
big     .byte ?
on_a    .byte ?
on_b    .byte ?
image   .byte ?
class   .byte ?
kind    .byte ?
wide    .byte ?
fine_a  .byte ?
fine_b  .byte ?
in_wind .byte ?
    .cerror * > $82
    .endv
LOADER_ZP = $40

    .virtual $82
; ---- what stays from race to race
ntsc    .byte ?
track   .byte ?         ; 0 to 3
cup     .byte ?         ; 0: a single race, else the number of the race
level   .byte ?         ; so much faster are the rivals than at the start (slower: negative), table.asm
turned  .byte ?         ; speeds and places of the rivals go round after each race
seed    .word ?
; ---- the picture
new_pic   .byte ?         ; 1: a new one, 2: its second frame, 0: nothing
newset  .byte ?
set     .byte ?         ; that we make: 0 or 2
grounds .byte ?         ; frames
target  .byte ?
before_ .byte ?         ; frames when the last steps were made
steps   .byte ?
ran     .byte ?         ; so many of them were made: things.asm
fifth   .byte ?
owed    .byte ?         ; frames that have no step yet
no_hud  .byte ?         ; 0: the panel was left out in the last picture
turn_of .byte ?         ; what the panel shows next
pic_no  .byte ?
k0      .byte ?         ; the first of the 180 directions in the picture
last_k0 .byte ?
way     .word ?         ; for the kerbs: 16 phases of 3 texels, 8.8
look    .word ?         ; the direction of the camera, 65536 = a full turn, 0 = north
looked  .word ?         ; the direction that the picture really has in the middle
stood   .word ?         ; the first direction in the last frame, 0 to 1439
next_block .byte ?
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
pull    .byte ?
draft   .byte ?         ; in the slipstream of somebody, steps
gone    .byte ?         ; steps since this rival steered the last time, and 6 / 4 of it
gone_up .byte ?
lap     .byte ?
lapmsg  .byte ?
place   .byte ?
total   .fill 3         ; 1/100, seconds, minutes
laptime .fill 3
lastlap .fill 3
sound   .byte ?
sound_t .byte ?
clock   .word ?         ; steps since GO, also behind the finish
rows_on .byte ?         ; arrive.asm: the rows at the place of the sky are there, so many, for whom, the time of the first one
rows_n  .byte ?
rowed   .byte ?
win_t   .word ?
rows_seen .byte ?       ; steps since all are here
zp_race_end
best    .fill 3
dx      .byte ?
dy      .byte ?
lead    .byte ?
parity  .byte ?
said    .byte ?         ; the message in the panel
frames = grounds
zp_end
    .endv
    .cerror zp_end > $100, "zero page"

    .virtual $0200
px_f    .byte ?         ; only for us
py_f    .byte ?
yaw_l   .byte ?
spd_l   .byte ?
px_l    .fill ACTORS    ; 1/64 texel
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
mines_out .byte ?       ; was there one?
racers_end
    .cerror * > $0300
    .endv
    .cerror racers_end - px_f > 255
    .virtual $2880
push_from = *              ; begin_race does not clear them: race_on.asm
push_t  .fill CRAFTS    ; it touched somebody: so many steps it is pushed; how fast in a picture, how fast it should be / 2
push_x  .fill CRAFTS
push_y  .fill CRAFTS
push_tpx .fill CRAFTS
push_tpy .fill CRAFTS
old_c   .fill CRAFTS    ; the class of its size and its view in the last picture: they change only when they are 3 beyond the limit, or a rival near it flickers
old_v   .fill CRAFTS
in_push .byte ?         ; 0: nobody is pushed
push_end
    .cerror * > $2900
    .endv
    .virtual $2980          ; our hovercraft in the four sets, 8 bytes each: four lines, four images; and four colours
o_y     .fill 32
o_p     = o_y + 4
o_c     .fill 32
f_n     .byte ?         ; the things in the sprites 0 to 3 above the line SWITCH_LINE: so many; which ones, the left edge in the first frame
f_id    .fill 4
f_xl    .fill 4
f_xh    .fill 4
coasted .byte ?         ; 1: in this picture they only go on as before
old_qa  .word ?
    .cerror * > $2a00
    .endv
    .virtual $2b80
v_q     .fill THINGS    ; how much the things in f_id move in a picture: direction, line; and the picture of that
    .cerror * > $2c00
    .endv
    .virtual $2c80
v_y     .fill THINGS
    .cerror * > $2d00
    .endv
    .virtual $2d80
v_on    .fill THINGS
    .cerror * > $2e00
    .endv
    .virtual $2a80
near_on .fill THINGS    ; the picture in which a thing was seen, not in the sprites 0 to 3: rivals far away steer and push like those that nobody sees
    .cerror * > $2b00
    .endv
    .virtual $0300
mine_x  .fill MINES     ; 4 texels
mine_y  .fill MINES
spot_there .fill BOXES
    .cerror * > $0314   ; vectors of the KERNAL
    .endv
    .virtual $031a
seen_id .fill 9         ; what is in the picture
seen_i  .fill 9
seen_xl .fill 9         ; its middle on the screen in the first frame
seen_xh .fill 9
seen_y  .fill 9         ; the line of the ground there
seen_mq .fill 9         ; how much more to the right, how much lower than in the last picture
seen_my .fill 9
s_fine  .fill 4         ; the four sets of values for a frame: two for the picture that is shown, two for the one that is made
s_phase .fill 4
s_msb   .fill 4
s_big   .fill 4
s_on    .fill 4
own_was .fill 4         ; the first of the images of our hovercraft in each set (0 and 2), $ff: none; and behind it that of the lower half
own_low = own_was + 1
s_far   .fill 4         ; so many of the sprites 0 to 3 are things far away until at_things
now_set .byte ?
now_far .byte ?         ; 8 * the set, $ff: they are ours in the whole picture
now_fine .byte ?
now_phase .byte ?
begin_by  .byte ?         ; the line in which the drawing must have begun
began   .byte ?
now_msb .byte ?
now_big .byte ?
now_on  .byte ?
seven_x .byte ?         ; sprite 7 is the big number until the ground begins
seven_y .byte ?
seven_c .byte ?
seven_p .byte ?
number_c .byte ?
number_p .byte ?
sort_h  .fill CRAFTS    ; the table: what counts most, then this, then this; who is first, second ... is in "order"
sort_m  .fill CRAFTS
sort_l  .fill CRAFTS
    .cerror * > $0400
    .endv

    .include "../build/ring/track.inc"  ; what belongs to a track, in the holes between the screens: data.py
    .virtual $c800          ; and variables there
r_q     .fill THINGS    ; into_list: where each thing was in the last picture: direction, line
r_y     .fill THINGS
r_on    .fill THINGS    ; and in which picture that was
    .cerror * > $c930, "the row of the ground there"
    .endv
    .virtual $c978
block_of .fill 256      ; image_block: where an image is, 0: nowhere
age     .fill BLOCKS
in_block .fill BLOCKS
s_x     .fill 32        ; the four sets of sprites
s_y     .fill 32
s_p     .fill 32
s_c     .fill 32
    .cerror * > $cbf8
    .endv

* = $0400
    .include "../src/tables.asm"
first_end
    .cerror * > $0800

* = $0800
rings   .block          ; it goes on at $6c00
    .include "../build/ring/rings.inc"
    .include "../build/ring/ringcode.asm"
    .bend

* = BOOK_AWAY + BOOK_SIZE
points  .fill CRAFTS
kept    .fill 3 * CRAFTS
home_l  .fill CRAFTS    ; when each came to the finish (clock); $ff..: not yet
home_h  .fill CRAFTS
    .cerror * > $6420

* = $6420
start:                  ; the cartridge has put this into the memory. x = its first bank
    stx home_bank+1
    txa                 ; the banks of the drawing and of the images
    clc
    adc #IMAGES_BANK
    sta first_images+1
    ldy #rings.ROWS - 1
-   txa
    clc
    adc rings.bank_0,y
    sta rings.bank_0,y
    txa
    clc
    adc rings.bank_1,y
    sta rings.bank_1,y
    dey
    bpl -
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
    lda #<stop_key
    sta $fffa
    lda #>stop_key
    sta $fffb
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
+
restart:
    ldx #$ff
    txs
    lda #LOAD_PICTURE
    jsr load
    lda #LOAD_MENU
    jsr load
    jsr P_BEFORE
    jsr title           ; -> track, cup
    lda beat            ; the time that somebody needed to choose
-   sec
    sbc #CRAFTS - 1
    bcs -
    adc #CRAFTS - 1
    sta turned
again:
    ldx #$ff
    txs
    ldx #BOOK_SIZE
-   lda BOOK - 1,x
    sta BOOK_AWAY - 1,x
    dex
    bne -
    lda #LOAD_RACE
    jsr load
    lda track
    clc
    adc #LOAD_TRACK
    jsr load
    jmp race_on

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
    ldx turned
    inx
    cpx #CRAFTS - 1
    bcc +
    ldx #0
+   stx turned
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

load:                   ; a = the number of a part (../spin/cart.asm). No interrupts; comes back with $01 = $35
    jsr rom_on
home_bank:
    ldx #0
    stx $de00
    jmp $8009

stop_key:               ; RESTORE: with RUN/STOP back to the start of the cartridge. With $01 = $37 the KERNAL comes here too ($0318)
    pha
    lda $01
    pha
    lda #$35
    sta $01
    lda #$7f
    sta $dc00
    lda $dc01
    bmi +
    jsr rom_on
    stx $d01a
    stx $d031           ; 1 MHz
-   stx $de00           ; bank 0; until it is there
    lda $8004
    cmp #$c3
    bne -
    jmp ($8000)
+   lda #$ff
    sta $dc00
    pla
    sta $01
    pla
    rti

rom_on:                 ; the ROMs, x = 0, a stays. A RESTORE goes through $0318 then, and there may be the loader: first an rti for it. The key bounces, a second one comes at once
    sei
    ldx #<$fec1
    stx $0318
    ldx #>$fec1
    stx $0319
    ldx #$37
    stx $01
    ldx #0
    rts

silence:                ; the title needs it too
    lda #0
    sta $d404
    sta $d40b
    sta $d412
    sta $d418
    rts

read_joy:               ; port 2. fired: how long fire is held
    lda $dc00
    eor #$ff
    and #31
    sta joy
    ldx #0
    and #16
    beq _none
    lda fired
    bne +
    inx                 ; just now
+   cmp #255
    beq +
    inc fired
+   stx press
    rts
_none:
    stx fired
    stx press
    rts

copy_image:             ; image x of the cartridge to block y. x, y stay
    tya
    jsr image_part
    sta image_to_0 + 1
    ora #16
    sta image_to_1 + 1
    eor #48
    sta image_to_2 + 1
    ora #16
    sta image_to_3 + 1
    tya
    lsr
    lsr
    ora #>$c000
    sta image_to_0 + 2
    sta image_to_1 + 2
    sta image_to_2 + 2
    sta image_to_3 + 2
    sty image_y + 1
    txa
    jsr image_part
    sta image_from_0 + 1
    ora #16
    sta image_from_1 + 1
    eor #48
    sta image_from_2 + 1
    ora #16
    sta image_from_3 + 1
    txa                 ; the first 128 are the same for all tracks
    bmi image_theme
    lsr
    lsr
    ora #>$8000
first_images:
    ldy #0              ; the bank: start writes it here
    bne image_there          ; always
image_theme:
    cmp #EFFECTS        ; our lower half with sparks and flames, the same for all tracks, in the bank behind the themes
    bcc +
    and #63
    lsr
    lsr
    ora #>$8000
    ldy first_images+1
    iny
    iny
    iny
    bne image_there     ; always
+   and #127
    lsr
    lsr
theme_at:
    ora #>$8000         ; begin_show writes these: two tracks in a bank
theme_bank:
    ldy #0
image_there:
    sta image_from_0 + 2
    sta image_from_1 + 2
    sta image_from_2 + 2
    sta image_from_3 + 2
    lda #$37
    sta $01
    sty $de00
    ldy #15
-
image_from_0 lda $8000,y
image_to_0   sta $c000,y
image_from_1 lda $8010,y
image_to_1   sta $c010,y
image_from_2 lda $8020,y
image_to_2   sta $c020,y
image_from_3 lda $8030,y
image_to_3   sta $c030,y
    dey
    bpl -
    lda #$35
    sta $01
image_y  ldy #0
    rts
image_part:                  ; the number of 64 bytes -> the lower half of the address
    and #3
    lsr
    ror
    ror
    rts
own_again:              ; at_things: y = 8 * the set
    lda now_msb
    and #$f0
    sta $d010
    lda now_big
    and #$f0
    sta $d017
    sta $d01d
    lda now_on
    ora #$0f
    sta $d015
own_sprites:            ; the sprites 0 to 3 are our hovercraft. y stays
    .for i = 0, i < 4, i += 1
    lda o_y + i,y
    sta $d001 + 2 * i
    .endfor
    .for i = 0, i < 4, i += 1
    lda o_p + i,y
    .for m in MATRICES
    sta m + $3f8 + i
    .endfor
    .endfor
    lda #OWN_X
    sta $d000
    sta $d004
    lda #OWN_X + 24
    sta $d002
    sta $d006
    lda #8
    sta $d027
    sta $d028
    lda o_c + 2,y
    sta $d029
    sta $d02a
    rts
    .include "coast.asm"
resident_end
    .cerror * > rings.DVT

    .cerror rings.EVENTS != $7800 || rings.CP1 + 512 > $7c00
* = $7c00
    .include "irq.asm"
irq_end
    .cerror * > $8000

* = $8000
program
    .include "race_on.asm"
program_end
    .cerror * > $c000

* = MENU_AT
menu
    .include "../src/title.asm"
    .include "../src/table.asm"
    .align $100
about   .binary "../build/about.bin"
menu_end
    .cerror * > menu + 4096
