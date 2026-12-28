; Rectangles, and the big letters made of them

block:                  ; x = column, a = line; bw, bh, bc = columns, lines, colour (twice). It must be inside of the picture
    clc
    adc buf_or
    sta _y
    stx _x
    lda #0
    sta ptr
_column:
    txa
    jsr page
    sta ptr+1
_y = * + 1
    ldy #0
    lda bh
    sta _n
    lda bc
-   sta (ptr),y
    iny
_n = * + 1
    ldx #0
    dec _n
    bne -
    inc _x
    dec bw
    bne _again
    rts
_again:
_x = * + 1
    ldx #0
    jmp _column

big_text:               ; our place, and 3 2 1 GO in the middle of the road
    lda state
    cmp #1
    beq _count
    cmp #2              ; also after the finish
    bcs +
_r1 rts
+   ldy #YELLOW * 17    ; our place
    ldx place
    dex
    beq +
    ldy #WHITE * 17
+   txa
    ldx #3
    jsr _sign
    ldx item            ; what we have
    beq +
    ldy _item_colours - 1,x
    txa
    clc
    adc #5
    ldx #144
    jsr _sign
+
    lda wrong
    cmp #WRONG_N
    bcc +
    lda frames
    and #16
    beq +
    lda #7              ; a big X
    ldx #74
    ldy #RED * 17
    jsr _sign
+   lda total+2         ; the first second
    ora total+1
    bne _r1
    lda #4
    ldx #66
    ldy #YELLOW * 17
    jsr _sign
    lda #5
    ldx #82
    ldy #YELLOW * 17
    jmp _sign
_count:
    lda timer
    ldx #2
-   cmp _times,x
    bcs _r
    dex
    bmi +
    cmp _times,x
    bcc -
+   inx
    txa
    ldx #74
    ldy #RED * 17
_sign:                  ; a = number, x = column, y = colour
    sty _c
    stx wb
    sta wa
    asl
    asl
    adc wa
    sta wa              ; its rows
    lda #6
    sta wb+1            ; line
_row:
    ldx wa
    lda _shapes,x
    sta acc
    lda wb
    sta cnt
-   lsr acc
    bcc +
    lda #4
    sta bw
    lda #7
    sta bh
_c = * + 1
    lda #0
    sta bc
    ldx cnt
    lda wb+1
    jsr block
+   lda cnt
    clc
    adc #4
    sta cnt
    lda acc
    bne -
    inc wa
    lda wb+1
    clc
    adc #7
    sta wb+1
    cmp #6 + 35
    bne _row
_r  rts
_times .byte 51, 101, 151
_shapes .byte %010, %011, %010, %010, %111      ; 1; the left point is bit 0
    .byte %111, %100, %111, %001, %111
    .byte %111, %100, %110, %100, %111
    .byte %101, %101, %111, %100, %100
    .byte %111, %001, %101, %101, %111
    .byte %111, %101, %101, %101, %111
    .byte %101, %000, %010, %000, %101      ; shot: a sight
    .byte %101, %010, %111, %010, %101      ; mine
    .byte %111, %101, %101, %101, %010      ; shield
    .byte %010, %101, %010, %101, %000      ; boost
_item_colours .byte RED * 17, INK * 17, AQUA * 17, ORANGE * 17
