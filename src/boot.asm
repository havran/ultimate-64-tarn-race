; Runs once, in the memory of the pictures.

boot:
    sei
    cld
    ldx #$ff
    txs
    lda #$7f
    sta $dc0d
    sta $dd0d
    lda $dc0d
    lda $dd0d
    lda #0
    sta $d015
    sta $d01a
    sta $d020
    sta $d021
    ldx #2
-   sta 0,x
    inx
    bne -
    lda #$34
    sta $01
    ldx #0
-   .for i = 0, i < 4, i += 1
    lda _chars + i * 256,x
    sta CHARS + i * 256,x
    .endfor
    lda _sky + 960,x
    sta SKY_MAP_6,x
    lda #10
    .for i = 0, i < 2, i += 1
    sta TEXT + i * 220,x
    .endfor
    inx
    bne -
-   .for i = 0, i < 4, i += 1     ; behind the characters
    lda _sky + i * 240,x
    sta SKY_MAP + i * 240,x
    .endfor
    inx
    bne -
    ldy #16
_f1 lda _map,x
_t1 sta MAP,x
    inx
    bne _f1
    inc _f1+2
    inc _t1+2
    dey
    bne _f1
    ldy #>(high_end - $f000 + 255)
_f2 lda high_from,x
_t2 sta $f000,x
    inx
    bne _f2
    inc _f2+2
    inc _t2+2
    dey
    bne _f2
    ldx #0
-   lda page_2_from,x
    sta $0200,x
    lda page_2_from + 256,x
    sta $0300,x
    inx
    bne -
-   lda page_5_from,x
    sta v_end,x
    inx
    bne -
-   lda page_5_from + 256,x
    sta v_end + 256,x
    inx
    cpx #SKY_MAP_6 - v_end - 256
    bne -
    lda #$35
    sta $01
    lda #<nothing
    sta $fffa
    lda #>nothing
    sta $fffb
    ldx #0
-   lda #WHITE
    sta $d800 + 8 * 40,x
    lda #0
    sta $d800,x
    inx
    bne -
    ldx #39
-   lda #8 + YELLOW     ; 8: multicolour. The colour of bits 11 in the rows of the sky
    .for i = 0, i < 3, i += 1
    sta $d800 + i * 40,x
    .endfor
    lda #8 + VIOLET
    .for i = 3, i < 8, i += 1
    sta $d800 + i * 40,x
    .endfor
    lda _wait,x
    sta TEXT + 9 * 40,x
    dex
    bpl -
    lda #$12            ; characters at $0800, screen at $0400
    sta $d018
    lda $dd00
    ora #3
    sta $dd00
    lda #$08
    sta $d016
    lda #$1b
    sta $d011
    lda #WHITE
    sta $d022
    lda #ROAD2
    sta $d023
    jsr speed_test
    jsr palette_on
    ldx #39
    lda #10
-   sta TEXT + 9 * 40,x
    dex
    bpl -
    ldx #$18
    lda #0
-   sta $d400,x
    dex
    bpl -
    lda #$34
    sta $01
    jsr hud_start
    jsr to_title
    lda #$35
    sta $01
    jsr start_show      ; the pictures of the hovercraft into the ends of the pages: over all this here, so from another place
    ldx #_holes_end - _holes - 1
-   lda _holes,x
    sta HOLES,x
    dex
    bpl -
    jmp HOLES
_holes:
    .logical HOLES
    sei
    ldx #$ff
    txs
    lda #$34
    sta $01
    lda #COLUMNS - 1    ; the last one first: so nothing is lost
    sta cnt
_column:
    lda cnt
    ldy #0
    sty ptr+1
    .for i = 0, i < 5, i += 1
    asl
    rol ptr+1
    .endfor
    sta ptr
    lda ptr+1
    clc
    adc #>craft_data
    sta ptr+1
    lda cnt
    jsr page
    sta _to+2
    ldy #31
-   lda (ptr),y
_to sta $ff00 + 2 * LINES,y
    dey
    bpl -
    dec cnt
    lda cnt
    cmp #$ff
    bne _column
    jmp main
    .cerror * > $1000, * - $1000
    .here
_holes_end
HOLES = SKY_MAP + 960       ; behind the map of the sky

_wait .text "       WAITING FOR THE 64 MHZ...        "
    .cerror * - _wait != 40
_chars .binary "../build/chars.bin"
    .cerror * - _chars > SKY_MAP - CHARS
    .fill 1024 - (* - _chars)
_sky .binary "../build/sky.bin"
_map .binary "../build/map.bin"

hud_start:
    ldx #39
-   lda _row_1,x
    sta ROW_1,x
    lda _row_2,x
    sta ROW_2,x
    dex
    bpl -
    rts
_row_1 .text " LAP 1/3   TIME 0:00.00   BEST -:--.--  "
_row_2 .text " SPEED                    DRIFT         "
    .cerror * - _row_1 != 80

; The turbo comes some seconds after a reset. A CIA timer counts at 1 MHz: 39835 cycles are 623 to 632 ticks at 64 MHz
speed_test:
    lda #0
    sta cnt
_again:
    lda #FAST
    sta TURBO
    lda #$ff
    sta $dd04
    sta $dd05
    lda #$19
    sta $dd0e
    ldx #31
-   ldy #0
-   dey
    bne -
    dex
    bne --
    lda #0
    sta $dd0e
    inc cnt
    lda $dd05
    cmp #$fd
    beq +
    lda #0
    sta cnt
+   lda cnt
    cmp #100
    bne _again
    rts

; Our colours through the Command Interface of the Ultimate (it must be "Enabled"). Without it: the colours of the C64
UCI_CONTROL = $df1c
UCI_DATA    = $df1d

palette_on:
    lda UCI_DATA        ; reads $c9 when it is there
    cmp #$c9
    bne _no
    lda #4              ; control target: set the palette
    sta UCI_DATA
    lda #$52
    sta UCI_DATA
    ldy #0
-   lda palette,y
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
_no rts
+   lda #2
    sta UCI_CONTROL
    ldy #0
-   lda UCI_CONTROL
    and #$32
    beq _no
    iny
    bne -
    rts
    .include "../build/palette.inc"

start_show:             ; I/O on, interrupts off
    lda #62             ; 63 cycles in a line, on NTSC 65
    sta period
    jsr is_ntsc
    lda ntsc
    beq +
    inc period
    inc period
+   lda period          ; this first round is shorter: the interrupts come some microseconds before the pixels
    sec
    sbc #3
    sta $dc04
    lda #0
    sta $dc05
    jsr next_line
    lda #$11
    sta $dc0e
    lda #100
-   sec
    sbc #1
    bne -
    lda period
    sta $dc04
    jsr find_target
    #irq_to C64_RASTER - 2, top
    sta $d01a
    lda #$1b
    sta $d011
    lda #0              ; one picture as a test: how long do the lines wait? SPARE is enough
    sta ticks
    cli
-   lda ticks
    cmp #2
    bcc -
-   lda $fffe           ; and to the end of that picture
    cmp #<bottom
    bne -
    sei
    lda steps
    clc
    adc period
    sec
    sbc #SPARE
    ldx #10
-   cpx $d012
    bne -
    pha
    jsr next_line
    tax
    pla
-   cpx $dc04           ; it has just been loaded: this one is for the next time
    ldx $dc04
    bcs -
    sta $dc04
-   cpx $dc04
    ldx $dc04
    bcs -
    lda period
    sta $dc04
    jsr find_target
    lda #0
    sta slips
    #irq_to 251, bottom
    rts

find_target:            ; what the timer shows MICROS after the start of a line
    jsr next_line
    sec
    sbc #MICROS
    bcs +
    adc period          ; + 1: carry is clear, so one more
    clc
    adc #1
+   sta target
    rts

next_line:              ; waits for the next raster line. a = the timer, exactly as in "line"
    lda $d012
-   cmp $d012
    beq -
    lda #$80            ; 1 MHz and back
    ldx #FAST
    sta TURBO
    stx TURBO
    lda $dc04
    rts

is_ntsc:                ; the highest raster line: 311 or 262
-   bit $d011
    bpl -
-   lda $d012
    cmp #$20
    bcs _pal
    bit $d011
    bmi -
    lda #1
    sta ntsc
_pal rts
    .cerror * > $a000
