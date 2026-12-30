; The map from the REU (turn/gen.py makes its contents): one copy of the island for each angle, a byte for each cell. No screen in reserve is needed: the copy takes place below the picture.
REU = $df00
WAY_AT = $010000

map_on:
    lda #0
    sta REU + 9         ; no interrupt, both addresses go up
    sta REU + 10
    sta REU + 8
    lda #((SCREEN & $3fff) >> 6) | ((CHARS & $3fff) >> 10)
    sta make_sc
    rts

find_place:             ; a = the angle -> what is copied, the fine scrolling, the place of our sprite
    sta angle
    ; across = y * cos - x * sin, down = -0.6 * (x * cos + y * sin), both from the middle of the world
    ldx #0
    stx sum
    stx sum+1
    stx sum_2
    stx sum_2+1
    lda px+1
    ldx px+2
    jsr _plain
    #part sin_lo, sin_hi
    ldx angle
    lda signs,x
    asl
    eor px+2
    eor #$80
    ldx #sum
    jsr _add
    #part low_cos_lo, low_cos_hi
    ldx angle
    lda signs,x
    eor px+2
    eor #$80
    ldx #sum_2
    jsr _add
    lda py+1
    ldx py+2
    jsr _plain
    #part cos_lo, cos_hi
    ldx angle
    lda signs,x
    eor py+2
    ldx #sum
    jsr _add
    #part low_sin_lo, low_sin_hi
    ldx angle
    lda signs,x
    asl
    eor py+2
    eor #$80
    ldx #sum_2
    jsr _add

    ldx #sum            ; points from the left edge of the map, less OWN_X: the left edge of the picture
    jsr _whole
    clc
    adc mid_x_lo,x
    tay
    lda wa+1
    adc mid_x_hi,x
    sta wa+1
    sec
    tya
    sbc #OWN_X
    sta wa
    lda wa+1
    sbc #0
    sta wa+1
    lda most_x_lo,x
    sta wb
    lda most_x_hi,x
    sta wb+1
    jsr _within         ; wc: how far it was outside; our sprite moves instead
    clc
    lda wc
    adc #24 + 7 + OWN_X - 12
    sta make_sx
    lda wc+1
    adc #0
    and #1
    sta make_sm
    lda wa
    and #7
    eor #$17
    sta make_x
    lda wa
    lsr wa+1
    ror
    lsr wa+1
    ror
    lsr wa+1
    ror
    sta cnt             ; the column

    ldx #sum_2
    jsr _whole
    clc
    adc mid_y_lo,x
    tay
    lda wa+1
    adc mid_y_hi,x
    sta wa+1
    sec
    tya
    sbc #OWN_Y
    sta wa
    lda wa+1
    sbc #0
    sta wa+1
    lda most_y_lo,x
    sta wb
    lda most_y_hi,x
    sta wb+1
    jsr _within
    clc
    lda wc
    adc #TOP + OWN_Y - 11
    sta make_sy
    lda wa
    and #7
    eor #7
    sta make_y
    lda wa
    lsr wa+1
    ror
    lsr wa+1
    ror
    lsr wa+1
    ror
    tay                 ; the row
    lda wide,x
    sta row_by
    #mul
    ldx angle
    clc
    lda wa
    adc cnt
    sta wa
    bcc +
    inc wa+1
    clc
+   lda wa
    adc at_lo,x
    sta row_lo
    lda wa+1
    adc at_mid,x
    sta row_mid
    lda at_hi,x
    adc #0
    sta row_hi
    rts

_plain:                 ; a, x -> ph, pl without sign
    cpx #$80
    bcc +
    eor #$ff
    adc #0              ; the carry is set
    sta pl
    txa
    eor #$ff
    adc #0
    sta ph
    rts
+   sta pl
    stx ph
    rts

_add:                   ; bit 7 of a: 1 = minus. The word at x
    tay
    bmi +
    clc
    lda 0,x
    adc wb
    sta 0,x
    lda 1,x
    adc wb+1
    sta 1,x
    rts
+   sec
    lda 0,x
    sbc wb
    sta 0,x
    lda 1,x
    sbc wb+1
    sta 1,x
    rts

_whole:                 ; the word at x / 32 -> a, wa+1; x = the angle
    lda 0,x
    sta wa
    lda 1,x
    ldy #0
    cmp #$80
    bcc +
    dey
+   sty wa+1
    ldx #3
-   asl wa
    rol
    rol wa+1
    dex
    bne -
    ldx angle
    rts

_within:                ; wa into 0 to wb, wc = what is left
    lda #0
    sta wc
    sta wc+1
    lda wa+1
    bpl +
    sta wc+1
    lda wa
    sta wc
    lda #0
    sta wa
    sta wa+1
    rts
+   sec
    lda wa
    sbc wb
    tay
    lda wa+1
    sbc wb+1
    bcc +
    sta wc+1
    sty wc
    lda wb
    sta wa
    lda wb+1
    sta wa+1
+   rts

show_map:               ; 16 rows of 40 bytes. The place in the memory of the C64 goes on by itself
    lda #<SCREEN
    sta REU + 2
    lda #>SCREEN
    sta REU + 3
    lda row_hi
    sta REU + 6
    ldx #$91            ; to the C64, now
    ldy #40
    .for r = 0, r < 16, r += 1
    lda row_lo
    sta REU + 4
    lda row_mid
    sta REU + 5
    .if r > 0
    lda row_hi
    sta REU + 6
    .endif
    sty REU + 7
    stx REU + 1
    .if r < 15
    clc
    lda row_lo
    adc row_by
    sta row_lo
    bcc +
    inc row_mid
    bne +
    inc row_hi
+
    .endif
    .endfor
    rts

ground_at:              ; the places at x and y (zero page) -> a and "tile": 0 road, 1 snow, 2 a pad, 3 a ramp, 6 the sea
    lda 1,x
    asl
    lda 2,x
    rol
    eor #$80
    sta REU + 4
    lda $0001,y
    asl
    lda $0002,y
    rol
    eor #$80
    ldx #0
    ldy #tile
get_byte:               ; from a = the page, x = the bank of the REU to the zero page
    sta REU + 5
    stx REU + 6
    sty REU + 2
    lda #0
    sta REU + 3
    lda #1
    sta REU + 7
    lda #$91
    sta REU + 1
    lda $0000,y
    rts

progress_at:
    lda py+2
    cmp #$80
    ror
    clc
    adc #32
    sta wa
    lda #0
    lsr wa
    ror
    lsr wa
    ror
    sta wb
    lda px+2
    cmp #$80
    ror
    clc
    adc #32
    ora wb
    sta REU + 4
    lda wa
    ldx #`WAY_AT
    ldy #wc
    jmp get_byte
