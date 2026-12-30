; The map that turns, on a plain C64 (1 MHz). A first try: one hovercraft drives over LAGOON LOOP, the way is always up on the screen.
; RAM = 0: a REU has the whole island as characters for each of 64 angles, for a picture 640 bytes are copied from it (from_reu.asm).
; RAM = 1: no REU, the C64 finds each character itself (from_ram.asm).
;
; $0800 program (RAM = 1: tables, then the program)   $4000 screen: rows 0 to 15 the map, 17 to 23 the panel   $4400 the second one (RAM = 1)   $4800 characters of the map   $5000 letters and the small map   $5400 sprites
; Places: 1/32 texel from the middle of the world (512, 512), 16 bits with sign, and 8 bits below. Angles: 65536 = a full turn, 0 = to the right of the map, then clockwise.

    .weak
RAM = 0
    .endweak
SCREEN  = $4000
SCREEN_2 = $4400
CHARS   = $4800
LETTERS = $5000
SPRITES = $5400
PANEL_ROW = 17
OWN_X   = 153           ; where we stand in the picture: points from its left edge, lines from its upper one
OWN_Y   = 90
TOP     = 55            ; the first line of the picture; the last one is 175
BLACK_AT = 176
PANEL_AT = 186
V_ROAD    = 83            ; speeds, 1/32 texel in a step (50 a second)
V_SNOW    = 46
V_BOOST   = 115
V_BRAKE   = 16
STEER   = 60
ROAD_COLOUR = 11        ; 00, 01, 10, 11: the same everywhere
SNOW_COLOUR = 1
SEA_COLOUR = 6
KERB_COLOUR = 2

    .include "../build/turn/tables.inc"

    .virtual 2
m1      .word ?         ; mul: into the tables of squares
m2      .word ?
m3      .word ?
m4      .word ?
wa      .word ?
wb      .word ?
wc      .word ?
wd      .word ?
sum     .word ?
sum_2   .word ?
ph      .byte ?
pl      .byte ?
neg     .byte ?
cnt     .byte ?
ntsc    .byte ?
fifth   .byte ?
ready   .byte ?         ; a new picture waits for the interrupt
missed  .byte ?         ; frames that had none
frames  .word ?
pictures .word ?
; ---- the picture that is being made, and the one that is shown
make_x  .byte ?         ; $d016 and $d011
make_y  .byte ?
make_sx .byte ?         ; our sprite: place, bit 8 of x, picture
make_sy .byte ?
make_sm .byte ?
make_sp .byte ?
make_dx .byte ?         ; the dot on the small map
make_dy .byte ?
make_sc .byte ?         ; $d018 of the map
now     .fill 9
row_lo  .byte ?         ; of the REU
row_mid .byte ?
row_hi  .byte ?
row_by  .byte ?
; ---- driving
joy     .byte ?
px      .fill 3         ; 1/256, low, high
py      .fill 3
new_x   .fill 3
new_y   .fill 3
yaw     .word ?         ; where it looks
way     .word ?         ; where it moves
view    .word ?         ; where the picture looks
angle   .byte ?         ; the number of the map
side    .word ?         ; how much it steers
speed   .word ?
want    .byte ?
boost   .byte ?
high    .word ?         ; lines above the ground
lift    .word ?
tile    .byte ?
progress .byte ?        ; how far along the way, 0 to 255
lap     .byte ?
clock   .fill 5         ; 1/50, 1/10, seconds, 10 seconds, minutes
best    .fill 5
turn_of .byte ?         ; what the panel shows next
zp_mine
    .endv

    .if RAM
WAY_AT = $0400             ; how far along the way: 32 x 32 places
    .include "../build/turn/ram_consts.inc"
* = TABLES
    .binary "../build/turn/ram_tables.bin"
    .cerror * != TABLES_END
    .else
* = $0800
    .endif
begin:
    jmp start
    .if RAM
    .include "from_ram.asm"
    .else
    .include "from_reu.asm"
    .endif

start:
    sei
    cld
    ldx #$ff
    txs
    lda #$35
    sta $01
    lda #0
    ldx #2
-   sta 0,x
    inx
    bne -
    sta $d011
    sta $d015
    sta $d020
    sta $d021
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #$ff
    sta $dc02
    lda #0
    sta $dc03
    lda #$3f            ; bank $4000
    sta $dd02
    lda #2
    sta $dd00
    ldy #>squares       ; the upper halves of the pointers stay
    sty m1+1
    iny
    iny
    sty m2+1
    iny
    iny
    sty m3+1
    iny
    iny
    sty m4+1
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
+   ldx #0
-   lda #10             ; spaces
    sta SCREEN,x
    sta SCREEN + $100,x
    sta SCREEN + $200,x
    sta SCREEN + $2e8,x
    .if RAM
    sta SCREEN_2,x
    sta SCREEN_2 + $100,x
    sta SCREEN_2 + $200,x
    sta SCREEN_2 + $2e8,x
    .endif
    lda #8 + KERB_COLOUR
    sta $d800,x
    sta $d900,x
    sta $da00,x
    lda #12
    sta $d800 + PANEL_ROW * 40,x
    sta $d800 + 1000 - 256,x
    inx
    bne -
    lda #0
    sta $7fff           ; what is seen between the rows
    sta $79ff
    lda #SNOW_COLOUR
    sta $d022
    lda #SEA_COLOUR
    sta $d023
    lda #0              ; the sprites: dark, light, ours, the dot
    sta $d025
    lda #1
    sta $d026
    lda #2
    sta $d027
    lda #10
    sta $d028
    lda #%00000001
    sta $d01c
    lda #0
    sta $d017
    sta $d01d
    sta $d01b
    lda #(SPRITES & $3fff) / 64 + 82
    sta SCREEN + $3f9
    .if RAM
    sta SCREEN_2 + $3f9
    .endif
    jsr panel_on
    ldx #1
-   lda begin_x,x
    sta px+1,x
    lda begin_y,x
    sta py+1,x
    lda begin_yaw,x
    sta yaw,x
    sta way,x
    sta view,x
    dex
    bpl -
    lda #250
    sta progress
    lda #$ff            ; nothing loaded yet
    sta angle
    jsr map_on
    jsr camera
    ldx #8
-   lda make_x,x
    sta now,x
    dex
    bpl -
    lda #<restore
    sta $fffa
    lda #>restore
    sta $fffb
    lda #<black
    sta $fffe
    lda #>black
    sta $ffff
    lda #3
    sta $d015
    lda #BLACK_AT - 2
    sta $d012
    lda #$10
    sta $d011
    lda #1
    sta ready
    sta $d01a
    sta $d019
    cli

main:                   ; a picture has as many steps as frames went by
-   lda ready
    bne -
work:
    sei
    lda missed
    ldx #0
    stx missed
    cli
    cmp #4
    bcc +
    lda #3
+   sta steps
    inc steps
next_step:
    lda ntsc            ; 60 frames, 50 steps
    beq +
    dec fifth
    bpl +
    lda #5
    sta fifth
    bne step_left
+   jsr step
step_left:
    dec steps
    bne next_step
    jsr camera
    jsr panel
worked:
    lda #1
    sta ready
    jmp main
steps .byte 0

; ---- the interrupts
black:                  ; line 174: below the picture black (a forbidden mode), or its lower edge would move with the scrolling
    pha
    txa
    pha
    lda #$50
    ora now+1
    ldx #BLACK_AT
-   cpx $d012
    bne -
    sta $d011           ; cycle 7 to 13, still in the border
    lda #PANEL_AT
    sta $d012
    lda #<panel_line
    ldx #>panel_line
leave:
    sta $fffe
    stx $ffff
    lda #1
    sta $d019
    pla
    tax
    pla
    rti

panel_line:             ; line 186: the panel in hires; the next row begins at line 191
    pha
    txa
    pha
    lda #0
    sta $d021
    lda #((SCREEN & $3fff) >> 6) | ((LETTERS & $3fff) >> 10)
    sta $d018
    lda #$17
    sta $d011
    lda #$08
    sta $d016
    inc frames
    bne +
    inc frames+1
+   lda ready
    bne _new
    inc missed
    jmp _done
_new:
    tya
    pha
    jsr show_map
    ldx #8
-   lda make_x,x
    sta now,x
    dex
    bpl -
    inc pictures
    bne +
    inc pictures+1
+   lda #0
    sta ready
    pla
    tay
_done:
    lda #250
    sta $d012
    lda #<next_frame
    ldx #>next_frame
    jmp leave

next_frame:             ; line 250: all for the picture of the next frame
    pha
    txa
    pha
    lda #ROAD_COLOUR
    sta $d021
    lda now + make_sc - make_x
    sta $d018
    lda now
    sta $d016
    lda now + make_y - make_x
    ora #$10
    sta $d011
    lda now + make_sx - make_x
    sta $d000
    lda now + make_sy - make_x
    sta $d001
    lda now + make_sm - make_x
    sta $d010
    lda now + make_sp - make_x
    sta SCREEN + $3f8
    .if RAM
    sta SCREEN_2 + $3f8
    .endif
    lda now + make_dx - make_x
    sta $d002
    lda now + make_dy - make_x
    sta $d003
    lda #BLACK_AT - 2
    sta $d012
    lda #<black
    ldx #>black
    jmp leave

restore:                ; RESTORE with RUN/STOP: from the start
    pha
    lda #$7f
    sta $dc00
    lda $dc01
    bmi +
    lda #$37
    sta $01
    lda #0
    sta $d01a
    sta $de00
    jmp ($8000)
+   lda #$ff
    sta $dc00
    pla
    rti

; ---- the place of the camera: the angle, then where we are on its map
camera:
    lda view            ; the nearest of the angles
    clc
    adc #<(65536 / ANGLES / 2)
    lda view+1
    adc #>(65536 / ANGLES / 2)
    lsr
    lsr
    jsr find_place      ; -> make_x, make_y, make_sx, make_sy, make_sm, and what show_map needs
    lda angle           ; the direction of our sprite: 0 = up on the screen
    asl
    asl
    sta wa
    sec
    lda yaw+1
    sbc wa
    clc
    adc #4
    lsr
    lsr
    lsr
    ldx boost
    beq +
    ora #32             ; flames
+   ldx high+1
    beq +
    and #31
    lsr
    ora #64             ; bigger in the air
+   clc
    adc #(SPRITES & $3fff) / 64
    sta make_sp
    sec                 ; higher
    lda make_sy
    sbc high+1
    sta make_sy
    lda px+2            ; the dot: 1/585 of the distance from the middle
    jsr _small
    adc #24 + (39 - SMALL) * 8 - 8 + 28 - 1 - 256
    sta make_dx
    lda py+2
    jsr _small
    adc #BLACK_AT + 15 + 28 - 2
    sta make_dy
    lda make_sm
    ora #2
    sta make_sm
    rts
_small:                 ; a * 7 / 16 with sign
    sta wa
    asl
    lda wa
    ror
    sta wb              ; / 2
    cmp #$80
    ror
    cmp #$80
    ror
    cmp #$80
    ror                 ; / 16
    eor #$ff
    sec
    adc wb
    clc
    rts

; ---- a * b. wa = the product of two bytes a and y
mul .macro
    sta m1
    sta m2
    eor #$ff
    sta m3
    sta m4
    sec
    lda (m1),y
    sbc (m3),y
    sta wa
    lda (m2),y
    sbc (m4),y
    sta wa+1
    .endm

; pl, ph (without sign) * the 16 bits at \1, \2 (a table, y = angle) / 65536 -> wb
part .macro
    ldy angle
    lda \1,y
    sta wd
    lda \2,y
    sta wd+1
    jsr product
    .endm
product:
    ldy ph
    lda wd+1
    #mul
    lda wa
    sta wb
    lda wa+1
    sta wb+1
    ldy ph
    lda wd
    #mul
    lda wa
    sta wc              ; the byte below
    clc
    lda wa+1
    adc wb
    sta wb
    bcc +
    inc wb+1
+   ldy pl
    lda wd+1
    #mul
    clc
    lda wa
    adc wc
    lda wa+1
    adc wb
    sta wb
    bcc +
    inc wb+1
+   rts

; ---- one step of 1/50 second
step:
    lda #$ff
    sta $dc00
    lda $dc00
    sta joy
    ldy #0              ; the stick -> side, softly
    lsr
    lsr
    lsr
    bcs +
    ldy #256 - STEER
+   lsr
    bcs +
    ldy #STEER
+   sty wa
    sec
    lda wa
    sbc side+1
    ldy #0              ; -120 to 120; / 4
    sty wb
    cmp #$80
    ror
    ror wb
    cmp #$80
    ror
    ror wb
    tay
    clc
    lda wb
    adc side
    sta side
    tya
    adc side+1
    sta side+1
    ; ---- turning: faster when it drives
    lda speed+1
    lsr
    lsr
    lsr
    tax
    lda _turning,x
    sta wd
    lda side+1
    bpl +
    eor #$ff
    clc
    adc #1
+   tay
    lda wd
    #mul
    ldx #4
-   lsr wa+1
    ror wa
    dex
    bne -
    lda side+1
    bmi _left
    clc
    lda yaw
    adc wa
    sta yaw
    lda yaw+1
    adc wa+1
    sta yaw+1
    jmp _turned
_left:
    sec
    lda yaw
    sbc wa
    sta yaw
    lda yaw+1
    sbc wa+1
    sta yaw+1
_turned:
    ldx #way            ; it slides a little: the way follows by 1/8
    jsr follow
    lda wa
    clc
    adc way
    sta way
    lda wa+1
    adc way+1
    sta way+1
    ldx #view           ; and the picture by 3/32
    jsr follow
    lda wa+1            ; 1/8 - 1/32
    sta wb+1
    lda wa
    ldx #2
-   ldy wb+1
    cpy #$80
    ror wb+1
    ror
    dex
    bne -
    sta wb
    sec
    lda wa
    sbc wb
    sta wa
    lda wa+1
    sbc wb+1
    sta wa+1
    clc
    lda wa
    adc view
    sta view
    lda wa+1
    adc view+1
    sta view+1
    ; ---- how fast
    lda boost
    beq +
    dec boost
    lda #V_BOOST
    bne _wanted
+   lda joy
    and #2
    bne +
    lda #V_BRAKE
    bne _wanted
+   lda high+1
    bne +
    lda tile
    cmp #1
    bne +
    lda #V_SNOW
    bne _wanted
+   lda #V_ROAD
_wanted:
    sta want
    cmp speed+1
    beq _fast
    bcc _slower
    ldy #0              ; faster: 1 unit a step, 4 with a boost
    lda #$f0
    ldx boost
    beq +
    lda #0
    ldy #4
+   clc
    adc speed
    sta speed
    tya
    adc speed+1
    sta speed+1
    cmp want
    bcc _fast
    lda want
    sta speed+1
    lda #0
    sta speed
    beq _fast
_slower:                ; by 1/16 of the difference
    sec
    lda speed+1
    sbc want
    sta wa
    lda #0
    ldx #4
-   lsr wa
    ror
    dex
    bne -
    sta wb
    sec
    lda speed
    sbc wb
    sta speed
    lda speed+1
    sbc wa
    sta speed+1
_fast:
    ; ---- in the air
    lda high+1
    ora high
    beq _ground
    clc
    lda high
    adc lift
    sta high
    lda high+1
    adc lift+1
    sta high+1
    bpl +
    lda #0              ; down again
    sta high
    sta high+1
    beq _ground
+   sec
    lda lift
    sbc #$20
    sta lift
    bcs _air
    dec lift+1
    jmp _air
_ground:
    lda tile
    cmp #2
    bne +
    lda #45             ; a pad
    sta boost
+   cmp #3
    beq _hop
    lda joy             ; fire
    and #$10
    bne _air
_hop:
    lda #1
    sta high
    lda #<$0240
    sta lift
    lda #>$0240
    sta lift+1
_air:
    ; ---- on
    ldx #0
    lda way+1
    clc
    adc #64             ; the cosine
    jsr move
    ldx #3
    lda way+1
    jsr move
    ldx #new_x
    ldy #new_y
    jsr ground_at
    cmp #6
    bne _both
    sec                 ; the sea: slower, and along the shore
    lda speed+1
    sbc #4
    bcs +
    lda #0
+   sta speed+1
    ldx #new_x
    ldy #py
    jsr ground_at
    cmp #6
    bne _x_only
    ldx #px
    ldy #new_y
    jsr ground_at
    cmp #6
    bne _y_only
    ldx #px
    ldy #py
    jsr ground_at
    jmp _there
_both:
    ldx #2
-   lda new_y,x
    sta py,x
    dex
    bpl -
_x_only:
    ldx #2
-   lda new_x,x
    sta px,x
    dex
    bpl -
    bmi _there
_y_only:
    ldx #2
-   lda new_y,x
    sta py,x
    dex
    bpl -
_there:
    ; ---- laps
    jsr progress_at     ; -> a, how far along the way
    tay
    sec
    sbc progress
    clc
    adc #64
    bmi _far            ; more than 63 away: another part of the way, that does not count
    sec
    sbc #64
    bmi _back
    cpy progress        ; over the line?
    bcs _same
    jsr new_lap
    jmp _same
_back:
    cpy progress
    bcc _same
    beq _same
    dec lap
_same:
    sty progress
_far:
    lda lap             ; the clock
    beq _done
    bmi _done
    ldx #0
-   inc clock,x
    lda clock,x
    cmp _most,x
    bcc _done
    lda #0
    sta clock,x
    inx
    cpx #5
    bne -
_done:
    rts
_most .byte 5, 10, 10, 6, 10
_turning                ; for speed / 8: 16 times what the full stick turns in a step, / 60
    .for i = 0, i < 16, i += 1
    .byte 117 * (35 + 65 * (i < 6 ? i * 8 + 4 : 51) / 51) / 100
    .endfor

follow:                 ; wa = (yaw - the angle at x) / 8
    sec
    lda yaw
    sbc 0,x
    sta wa
    lda yaw+1
    sbc 1,x
    ldx #3
-   cmp #$80
    ror
    ror wa
    dex
    bne -
    sta wa+1
    rts

move:                   ; new_x or new_y (x = 0, 3) = the old place + speed * the sine of a
    stx wb
    tax
    lda sine,x
    sta neg
    bpl +
    eor #$ff
    clc
    adc #1
+   tay
    lda speed+1
    #mul
    asl wa
    rol wa+1            ; 1/256, 1/32 texel
    ldx wb
    lda neg
    bmi _minus
    clc
    lda px,x
    adc wa
    sta new_x,x
    lda px+1,x
    adc wa+1
    sta new_x+1,x
    lda px+2,x
    adc #0
    sta new_x+2,x
    rts
_minus:
    sec
    lda px,x
    sbc wa
    sta new_x,x
    lda px+1,x
    sbc wa+1
    sta new_x+1,x
    lda px+2,x
    sbc #0
    sta new_x+2,x
    rts

new_lap:
    ldx lap
    inc lap
    beq _clear
    bmi _clear
    cpx #0
    beq _clear
    ldx #4              ; the best one?
-   lda clock,x
    cmp best,x
    bcc _better
    bne _old
    dex
    bpl -
_old:
    lda best
    ora best+1
    ora best+2
    ora best+3
    ora best+4
    bne _clear
_better:
    ldx #4
-   lda clock,x
    sta best,x
    dex
    bpl -
_clear:
    ldx #4
    lda #0
-   sta clock,x
    dex
    bpl -
    rts

; ---- the panel
AT = SCREEN + PANEL_ROW * 40
say .macro              ; row, column, colour, text
    ldx #len(_text) - 1
-   lda _text,x
    sta AT + \1 * 40 + \2,x
    dex
    bpl -
    bmi +
_text .text \4
+
    .endm

panel_on:
    #say 1, 2, 0, "LAP"
    #say 2, 2, 0, "TIME"
    #say 3, 2, 0, "BEST"
    #say 5, 2, 0, "SPEED"
    .if RAM
    #say 6, 2, 0, "FROM RAM"
    .else
    #say 6, 2, 0, "FROM THE REU"
    .endif
    ldx #0
    lda #SMALL_AT       ; the small map
    clc
-
    .for r = 0, r < SMALL, r += 1
    sta AT + r * 40 + 38 - SMALL,x
    adc #SMALL
    .endfor
    sbc #SMALL * SMALL - 2
    clc
    inx
    cpx #SMALL
    bne -
    ldx #SMALL - 1
    lda #14
-
    .for r = 0, r < SMALL, r += 1
    sta $d800 + (PANEL_ROW + r) * 40 + 38 - SMALL,x
    .endfor
    dex
    bpl -
    ldx #13
-   lda #13
    sta $d800 + (PANEL_ROW + 5) * 40 + 8,x
    lda #1
    sta $d800 + (PANEL_ROW + 1) * 40 + 8,x
    sta $d800 + (PANEL_ROW + 2) * 40 + 8,x
    sta $d800 + (PANEL_ROW + 3) * 40 + 8,x
    dex
    bpl -
    rts

panel:                  ; a part of it for each picture
    inc turn_of
    lda turn_of
    and #3
    beq _speed
    cmp #1
    beq _lap
    cmp #2
    beq _time
    ldx #best
    ldy #40
    bne _at
_time:
    ldx #clock
    ldy #0
_at:
    lda 4,x
    sta AT + 80 + 8,y
    lda #":"
    sta AT + 80 + 9,y
    lda 3,x
    sta AT + 80 + 10,y
    lda 2,x
    sta AT + 80 + 11,y
    lda #"."
    sta AT + 80 + 12,y
    lda 1,x
    sta AT + 80 + 13,y
    rts
_lap:
    lda lap
    bpl +
    lda #0
+   cmp #10
    bcc +
    lda #9
+   sta AT + 40 + 8
    rts
_speed:
    lda speed+1
    lsr
    lsr
    lsr
    sta wa
    ldx #13
-   lda #"-"
    cpx wa
    bcs +
    lda #"#"
+   sta AT + 200 + 8,x
    dex
    bpl -
    rts

    .align $100
squares .binary "../build/turn/squares.bin"
sine    .binary "../build/turn/sine.bin"
    .if RAM
    .include "../build/turn/ram_angles.inc"
track_data .fill 6      ; where one begins and looks to: written by the cartridge
begin_x = track_data
begin_y = track_data + 2
begin_yaw = track_data + 4
page_of .fill 256 + 39  ; the page of each row of the world
    .else
    .include "../build/turn/angles.inc"
begin_x .word START_X
begin_y .word START_Y
begin_yaw .word START_YAW
    .endif
program_end
    .cerror * > SCREEN, "the program is too long"

* = CHARS
    .if RAM
    .binary "../build/turn/ram_chars.bin"
    .else
    .binary "../build/turn/chars.bin"
    .endif
* = LETTERS
    .binary "../build/turn/letters.bin"
* = SPRITES
    .binary "../build/turn/sprites.bin"
    .byte %11100000, 0, 0, %11100000, 0, 0, %11100000, 0, 0
    .fill 54, 0
    .if RAM
    .include "../build/turn/ram_classes.inc"
row_code
    #make_row
    .cerror * > MAP_AT
    .endif
image_end
