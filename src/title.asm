; The title: all tracks as small maps, one and two players as hovercraft. It comes from the REU to the place of the tiles (enter.asm); record.asm brings
; the tiles back. Its own colours, so that each map has those of its track (tools/title.py), and its own interrupts for the sky.
; Runs with $01 = $35. Picture A is seen; B has the maps only, what is behind the dots.

MAPS_AT = 3             ; line
CARDS_AT = 80
CARD_HIGH = 29
LOGO_X = 24 + 64
LOGO_Y = 53
DOT_COUNT = 4
REGS = 32

title:                  ; -> a = 1: two players. No interrupts before and after
    ldx #$18            ; silence: nobody calls "noises" here, the engine went on for ever (found by the user)
    lda #0
    sta sound_t
-   sta $d400,x
    dex
    bpl -
    ldx #0
    stx shown
    stx pending
    stx buf_or
    stx loaded          ; then everything of the track is loaded for the race, and record.asm brings the tiles
    lda #16             ; fire that is still held from the table does not start a race
    sta fired
    lda cup
    beq +
    stx track           ; back from a cup: it begins with the first track
    lda #1
    sta cup
+
    jsr clear
    jsr colours_on
; ---- sprites, and what they had before
    ldx #REGS - 1
-   ldy _regs,x
    lda $d000,y
    sta _old,x
    lda _new,x
    sta $d000,y
    dex
    bpl -
    ldx #7
-   lda TEXT + $3f8,x   ; there is program too
    sta _old_at,x
    txa
    and #3
    clc
    adc #logo / 64
    sta TEXT + $3f8,x
    dex
    bpl -
    lda #<sky_first     ; "first" of one.asm
    sta OVER+1
    lda #>sky_first
    sta OVER+2
    ldx #TRACKS - 1     ; the maps
-   txa
    pha
    jsr small_map
    pla
    tax
    dex
    bpl -
    lda #0
    jsr card
    lda #1
    jsr card
    jsr new_track
    #irq_to 251, bottom
    lda #251
-   cmp $d012
    bne -
    lda #$1b
    sta $d011
    cli
_loop:
-   lda ticks           ; from here on we have time until the first line of the picture
    beq -
    lda #0
    sta ticks
    jsr read_joy
    jsr stop
    bcs +
    jsr leave
+   lda #$35
    sta $01
    lda press
    bne _start
    jsr choose
    inc beat
    bne _same
    lda cup             ; every five seconds the dots go to the next track of the cup
    beq _same
    jsr dots_off
    ldx track
    inx
    txa
    and #TRACKS - 1
    sta track
    jsr way_of
_same:
    lda beat
    and #15
    bne +
    jsr map_frames          ; the frame blinks, the hovercraft move
    lda menu
    jsr card
+   jsr dots
    jmp _loop
_start:
    sei
    lda beat            ; other boxes and lanes in each race
    sta seed+1
    lda #$0b            ; load.asm switches it on again
    sta $d011
    jsr clear
    ldx #7
-   lda _old_at,x
    sta TEXT + $3f8,x
    dex
    bpl -
    ldx #REGS - 1
-   ldy _regs,x
    lda _old,x
    sta $d000,y
    dex
    bpl -
    lda #0
    sta ticks
    sta REU+8
    ldx #CRAFTS - 1
-   sta points,x
    dex
    bpl -
    lda beat            ; who has which speed is another one each time
    and #7
    sta cnt
-   dec cnt
    bmi +
    jsr next_favourite
    jmp -
+   ldx #<_fire         ; what fire does when the table is there: into the text of words.asm
    ldy #>_fire
    lda cup
    beq _go
    lda #0
    sta track
    ldx #<_fire_cup
    ldy #>_fire_cup
_go stx REU+2
    sty REU+3
    lda #<(fire_row - TEXT)
    sta REU+4
    lda #$42 + ((fire_row - TEXT) >> 8)
    sta REU+5
    lda #40
    ldy #STASH
    sta REU+7
    sty REU+1
    lda #<_hold         ; instead of what whom_to_beat.asm wrote
    sta REU+2
    lda #>_hold
    sta REU+3
    lda #28
    sta REU+4
    sta REU+7
    lda #8
    sta REU+5
    sty REU+1
    lda menu
    rts
_hold   .text "HOLD FIRE AND STEER - DRIFT "
_fire   .text " FIRE - AGAIN  RIGHT - NEXT  DOWN - MENU"
_fire_cup .text " FIRE - POINTS OF THE CUP               "
_regs   .byte range(17), $15, $17, $1b, $1c, $1d, $25, $26, range($27, $2f)
        .cerror * - _regs != REGS
_new    .for i = 0, i < 8, i += 1
        .byte LOGO_X + 48 * (i & 3) + 3 * (i >> 2), LOGO_Y + 3 * (i >> 2)
        .endfor
        .byte 0, $ff, $ff, 0, 0, $ff, 0, 0
        .fill 4, YELLOW
        .fill 4, INK
        .cerror * - _new != REGS
_old    .fill REGS
_old_at .fill 8
beat    .byte 0
next_favourite:         ; as in record.asm
    lda speeds + 1
    pha
    lda slots + 1
    pha
    ldx #1
-   lda speeds + 1,x
    sta speeds,x
    lda slots + 1,x
    sta slots,x
    inx
    cpx #CRAFTS - 1
    bne -
    pla
    sta slots,x
    pla
    sta speeds,x
    rts

clear:                  ; both pictures black. What is behind them stays
    ldx #COLUMNS - 1
    lda #0
    sta ptr
_column:
    txa
    jsr page
    sta ptr+1
    ldy #2 * LINES - 1
    lda #0
-   sta (ptr),y
    dey
    bne -
    sta (ptr),y
    dex
    cpx #$ff
    bne _column
    rts

choose:                 ; up or down: how many players, left or right: the track; behind the last one comes the cup
    lda joy
    and #15
    cmp stick
    sta stick
    beq _r
    tay                 ; pressed just now, not let go
    beq _r
    cpy #4
    bcs _track
    lda menu
    eor #1
    sta menu
    lda #0
    jsr card
    lda #1
    jmp card
_r  rts
_track:
    jsr dots_off
    ldx track
    lda cup
    beq +
    ldx #TRACKS
+   lda joy
    and #8
    beq _left
    cpx #TRACKS
    bne +
    ldx #$ff
+   inx
    bpl _new            ; always
_left:
    dex
    bpl _new
    ldx #TRACKS
_new:
    lda #0
    cpx #TRACKS
    bne +
    tax
    lda #1
+   sta cup
    stx track
    .cerror TRACKS & (TRACKS - 1)
new_track:              ; its text, its record, its way
    jsr way_of
    lda #$19
    ldx #3
    ldy #0
    jsr get_page
    ldx #79
-   lda where + I_text,x
    sta ROW_1,x
    dex
    bpl -
    lda cup
    beq _one
    ldx #39
-   lda _cup,x
    sta ROW_1,x
    dex
    bpl -
    ldy #0              ; the most points
    lda cup_best
    beq _drawn
    sec
-   sbc #10
    bcc +
    iny
    bne -               ; always
+   adc #10
    sta ROW_1 + 33
    tya
    bne +
    lda #10
+   sta ROW_1 + 32
_drawn:
    jmp map_frames
_one:
    lda laptime+2
    bmi +
    ldx #laptime - total
    ldy #32
    jsr time
+   jmp map_frames
_cup    .byte CUP_ROW
way_of:                 ; its way, and the dots start at the line, one behind the other
    lda #$18
    ldx #0
    ldy #1
    jsr get_page
    ldx #DOT_COUNT - 1
-   txa
    sta dot_h,x
    lda #0
    sta dot_l,x
    dex
    bpl -
    rts
get_page:                   ; a = which page of the track, y = 1: 256 bytes to "where", x = 3: 3 bytes to "laptime"
    sta wa
    lda #<where
    sta REU+2
    lda #>where
    sta REU+3
    cpx #0
    beq +
    lda #<laptime
    sta REU+2
    lda #0
    sta REU+3
+   stx REU+7
    sty REU+8
    lda #0
    sta REU+4
    lda track
    asl
    asl
    asl
    asl
    asl
    ora wa
    sta REU+5
    lda #2
    sta REU+6
    lda #FETCH
    sta REU+1
    lda #0
    sta REU+6
    rts

; ---- rectangles
map_frames:                 ; around the maps: what is chosen has the bright one, the cup has all of them
    lda #TRACKS - 1
    sta li
_frame:
    jsr pulse
    lda cup
    bne +
    lda li
    cmp track
    beq +
    ldy #ROAD2 * 17
+   lda li
    jsr times_40
    tax
    inx
    lda #MAPS_AT - 2
    sta box_y
    lda #38
    sta box_w
    lda #76
    sta box_h
    jsr box
    dec li
    bpl _frame
    rts
box:                    ; x = column, box_y, box_w, box_h, y = colour: a frame of 2 points
    sty bc
    stx box_x
    lda #1
    jsr _tall
    lda box_x
    clc
    adc box_w
    sbc #0              ; the carry is clear: 1 less
    tax
    lda #1
    jsr _tall
    lda box_h
    clc
    adc box_y
    sbc #1              ; 2 less
    jsr _wide
    lda box_y
_wide:                  ; a = line
    ldx #2
    stx bh
    ldx box_w
    stx bw
    ldx box_x
    jmp block
_tall:                  ; x = column
    sta bw
    lda box_h
    sta bh
    lda box_y
    jmp block
box_x   .byte 0
box_y   .byte 0
box_w   .byte 0
box_h   .byte 0
pulse:                  ; -> y = the colour of what is chosen. a stays, Z is clear
    ldy #YELLOW * 17
    pha
    lda beat
    and #16
    beq +
    ldy #ORANGE * 17
+   pla
    cpy #0
    rts
times_40:
    sta wa
    asl
    asl
    adc wa
    asl
    asl
    asl
    rts

; ---- the maps
small_map:              ; a = which
    pha
    jsr times_40
    clc
    adc #2
    sta li              ; column
    pla                 ; from the REU, each column into both pictures
    asl
    asl
    asl
    asl
    sta mp+1
    lda #0
    sta mp
    sta REU+8
    lda #3
    sta REU+6
    lda #36
    sta cnt
_column:
    lda li
    jsr page
    ldx #MAPS_AT
    jsr _get
    ldx #MAPS_AT + LINES
    jsr _get
    clc
    lda mp
    adc #72
    sta mp
    bcc +
    inc mp+1
+   inc li
    dec cnt
    bne _column
    lda #0
    sta REU+6
    rts
_get:                   ; a stays
    stx REU+2
    sta REU+3
    ldx mp
    stx REU+4
    ldx mp+1
    stx REU+5
    ldx #72
    stx REU+7
    ldx #FETCH
    stx REU+1
    rts

; ---- one player, two players
card:                   ; a = 0 or 1
    sta which
    tax
    lda _columns,x
    clc
    adc #1
    tax                 ; empty
    lda #76
    sta bw
    lda #CARD_HIGH - 4
    sta bh
    lda #0
    sta bc
    lda #CARDS_AT + 2
    jsr block
    lda #CARDS_AT
    sta box_y
    lda #78
    sta box_w
    lda #CARD_HIGH
    sta box_h
    jsr pulse
    ldx which
    cpx menu
    beq +
    ldy #ROAD2 * 17
+   lda _columns,x
    tax
    jsr box
    lda which           ; who
    sta li
-   jsr _ship
    dec li
    bpl -
; ---- the words
    ldx which
    lda _texts_l,x
    sta _text+1
    lda _texts_x,x
    sta px
    stx px+1
    ldy #WHITE * 17
    cpx menu
    beq +
    ldy #ROAD2 * 17
+   sty pen
    ldx #0
_letter:
    stx group
_text
    lda text_1,x
    bmi _done
    sta mp              ; * 8 + CHARS
    lda #>CHARS / 8
    sta mp+1
    .for i = 0, i < 3, i += 1
    asl mp
    rol mp+1
    .endfor
    ldy #6
_line:
    sty wb
    lda (mp),y
    sta wa
    tya
    clc
    adc #CARDS_AT + 11
    tay
    ldx #0
_point:
    asl wa
    bcc +
    jsr plot
+   inx
    cpx #5
    bne _point
    ldy wb
    dey
    bpl _line
    lda #6
    jsr right
    ldx group
    inx
    bne _letter         ; always
_done:
    rts
_ship:                  ; li = 0 or 1, in the card "which"
    ldx li
    beq +
    inx                 ; the second player has the colours of number 2
+   jsr colours
    ldx which
    cpx menu
    beq _chosen
    ldx #15             ; only dark
-   lda #ROAD
    cpx #INK
    bne +
    txa
+   sta tint_l,x
    asl
    asl
    asl
    asl
    sta tint_r,x
    dex
    bpl -
_chosen:
    lda #86             ; 3/4 of the picture
    sta wb
    jsr size
    lda which
    asl
    adc li
    tax
    lda _ships,x
    sta d_left
    lda #0
    sta d_left+1
    lda #CARDS_AT + 2
    sta d_top
    ldy #0              ; which picture
    ldx which
    cpx menu
    bne +
    lda beat            ; looks to the left, to us, to the right, to us
    lsr
    lsr
    lsr
    lsr
    adc li              ; not both the same
    and #3
    tay
+   lda _first,y
    sta d_first
    lda _flip,y
    sta d_flip
    jmp draw
_first  .byte 0, 32, 0, 32
_flip   .byte 0, 0, 0, 63
_columns .byte 1, 81
_ships  .byte 10, 0, 168, 210
_texts_l .byte <text_1, <text_2
_texts_x .byte 72, 4        ; + 256 for the second one
which   .byte 0
px      .word 0
pen     .byte 0
text_1  .text "1 PLAYER"
        .byte $ff
text_2  .text "2 PLAYERS"
        .byte $ff
        .cerror (>text_1) != (>text_2)

right:                  ; a: px so many points further
    clc
    adc px
    sta px
    bcc +
    inc px+1
+   rts

plot:                   ; x = points right of px, y = line, pen. x and y stay. Picture A
    txa
    clc
    adc px
    sta _l
    lda px+1
    adc #0
    lsr
_l = * + 1
    lda #0
    ror
    php
    jsr page
    sta ptr+1
    lda #0
    sta ptr
    lda (ptr),y
    plp
    bcs +
    eor pen
    and #$f0
    eor pen
    sta (ptr),y
    rts
+   eor pen
    and #$0f
    eor pen
    sta (ptr),y
    rts

; ---- four dots drive over the map that is chosen
dots:
    jsr dots_off
    ldx #DOT_COUNT - 1
_dot:
    stx li
    clc
    lda dot_l,x
    adc _speeds,x
    sta dot_l,x
    bcc +
    inc dot_h,x
    lda dot_h,x
    cmp where + I_numbers
    bne +
    lda #0
    sta dot_h,x
+   lda dot_h,x         ; between this point and the next one
    tax
    inx
    cpx where + I_numbers
    bne +
    ldx #0
+   stx group
    ldy #0
    jsr _between
    pha
    ldy #WAY_MAX
    jsr _between
    clc
    adc #MAPS_AT - 1
    ldx li
    sta dot_y,x
    pla
    sec                 ; its left edge in the map
    sbc #1
    lsr
    sta wb              ; column
    lda #0
    rol
    tay                 ; 1: right half
    lda track
    jsr times_40
    clc
    adc #2
    adc wb
    sta dot_x,x
    asl
    sta px
    lda #0
    rol
    sta px+1
    tya
    jsr right
    ldx li
    lda _pens,x
    sta pen
    ldy dot_y,x
    lda #3
    sta cnt
-   ldx #2
-   jsr plot
    dex
    bpl -
    iny
    dec cnt
    bne --
    ldx li
    lda #1
    sta seen,x
    dex
    bmi +
    jmp _dot
+   rts
_speeds .byte 27, 30, 26, 28
_pens   .byte ORANGE * 17, RED * 17, AQUA * 17, WHITE * 17
_between:               ; y = 0: x, WAY_MAX: y. group = the next point -> a: points of the small map
    sty wb
    ldx li
    lda dot_l,x
    sta fac
    lda dot_h,x
    clc
    adc wb
    sta acc
    tay
    lda group
    adc wb              ; the carry is clear
    tax
    lda #0
    sta arg+1
    lda where + I_way,x
    sec
    sbc where + I_way,y
    bcs +
    eor #$ff
    adc #1
    sta arg
    jsr mul
    ldy acc
    lda where + I_way,y
    sec
    sbc res
    jmp ++
+   sta arg
    jsr mul
    ldy acc
    lda where + I_way,y
    clc
    adc res
+   sta arg
    lda #72
    sta fac
    jsr mul
    lda res
    rts

dots_off:               ; what was behind them, from picture B
    ldx #DOT_COUNT - 1
_dot:
    lda seen,x
    beq _next
    lda dot_x,x
    jsr _column
    lda dot_x,x
    clc
    adc #1
    jsr _column
_next:
    dex
    bpl _dot
    rts
_column:
    jsr page
    sta ptr+1
    sta tp+1
    lda #0
    sta ptr
    lda #LINES
    sta tp
    ldy dot_y,x
    lda #3
    sta cnt
-   lda (tp),y
    sta (ptr),y
    iny
    dec cnt
    bne -
    rts
dot_l   .fill DOT_COUNT, 0
dot_h   .fill DOT_COUNT, 0
dot_x   .fill DOT_COUNT, 0
dot_y   .fill DOT_COUNT, 0
seen    .fill DOT_COUNT, 0

; ---- the sky: the panorama moves slowly, its colours change at some lines. 38 columns, so nothing is missing at the left edge
sky_first:              ; at the beginning of a frame
    lda #0
    sta band
    lda pan
    eor #1
    sta pan
    beq +
    inc pan_x
    bne +
    inc pan_x+1
    lda pan_x+1
    cmp #>1280
    bne +
    lda #0
    sta pan_x+1
+   lda pan_x
    and #7
    eor #$17
    sta $d016
    lda pan_x+1
    sta pan_h
    lda pan_x
    .for i = 0, i < 3, i += 1
    lsr pan_h
    ror
    .endfor
    sta pan_h
    lda #<TEXT
    sta REU+2
    lda #>TEXT
    sta REU+3
    ldx #0
    stx REU+8
-   lda pan_h
    sta REU+4
    stx REU+5
    lda #40
    sta REU+7
    lda #FETCH
    sta REU+1
    inx
    cpx #7
    bne -
    lda #BLUE
    sta $d021
    lda #YELLOW
    jsr logo_colour
    #irq_to BANDS[0], sky_next
    rts
BANDS = [67, 75, 83, 107]
logo_colour:
    sta $d027
    sta $d028
    sta $d029
    sta $d02a
    rts
sky_next:
    pha
    lda $01
    pha
    lda #$35
    sta $01
    txa
    pha
band = * + 1
    ldx #0
    lda _colours,x
    sta $d021
    lda _logos,x
    jsr logo_colour
    inc band
    lda _lines + 1,x
    sta $d012
    cpx #len(BANDS) - 1
    bne +
    lda #$08            ; the picture has 40 columns
    sta $d016
    lda #<top
    sta $fffe
    lda #>top
    sta $ffff
+   lda #40             ; as in sky_end
-   sbc #1
    bcs -
    lda #1
    sta $d019
    pla
    tax
    pla
    sta $01
    pla
    rti
_lines  .byte BANDS, C64_RASTER - 2
_colours .byte VIOLET, VIOLET, SKY, AQUA
_logos  .byte YELLOW, ORANGE, ORANGE, ORANGE
pan    .byte 0
pan_x      .word 0
pan_h      .byte 0

; ---- its colours, as in load.asm
colours_on:
    lda UCI_DATA
    cmp #$c9
    bne _r
    lda #4
    sta UCI_DATA
    lda #$52
    sta UCI_DATA
    ldy #0
-   lda _palette,y
    sta UCI_DATA
    iny
    cpy #48
    bne -
    lda #1
    sta UCI_CONTROL
    ldx #0
    ldy #0
    lda #10
    sta cnt
-   lda UCI_CONTROL
    and #$30
    cmp #$20
    beq +
    inx
    bne -
    iny
    bne -
    dec cnt
    bne -
_r  rts
+   lda #2
    sta UCI_CONTROL
    ldy #0
-   lda UCI_CONTROL
    and #$32
    beq _r
    iny
    bne -
    rts
_palette .binary "../build/title.bin", 256, 48
    .align 64
logo    .binary "../build/title.bin", 0, 256
title_end
    .cerror * > TILES + TILES_SIZE, "too long", * - TILES - TILES_SIZE
