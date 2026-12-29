; Products, directions

SQ = $c000              ; f(n) = n * n / 4 for 0 to 510, low and high; then f(n - 255)
SQ_L = SQ
SQ_H = SQ + $200
SQ2_L = SQ + $400
SQ2_H = SQ + $600

make_tables:
    ldx #0              ; the high bytes of the pointers never change
    lda #>SQ_L
    sta m1l+1
    lda #>SQ_H
    sta m1h+1
    lda #>SQ2_L
    sta m2l+1
    lda #>SQ2_H
    sta m2h+1
    lda #0              ; f(n) = f(n - 1) + n / 2, so f(n) grows by int(n / 2)
    sta wa
    sta wa+1
    sta wb              ; n
    sta wb+1
    lda #0
    sta ptr
    lda #>SQ_L
    sta ptr+1
_all:
    ldy #0
    lda wa
    sta (ptr),y
    lda ptr+1
    pha
    clc
    adc #2
    sta ptr+1
    lda wa+1
    sta (ptr),y
    pla
    sta ptr+1
    inc wb
    bne +
    inc wb+1
+   lda wb+1
    lsr
    lda wb
    ror
    clc
    adc wa
    sta wa
    bcc +
    inc wa+1
+   inc ptr
    bne _all
    inc ptr+1
    lda ptr+1
    cmp #>SQ_H
    bne _all
    ldx #0              ; f(n - 255) = f(255 - n)
-   txa
    eor #$ff
    tay
    lda SQ_L,x
    sta SQ2_L,y
    lda SQ_H,x
    sta SQ2_H,y
    lda SQ_L+1,x
    sta SQ2_L+$100,x
    lda SQ_H+1,x
    sta SQ2_H+$100,x
    inx
    bne -
    rts

mul_y:                  ; y times the number in m1l, m1h (and the other way round in m2l, m2h) -> wb. x stays
    sec
    lda (m1l),y
    sbc (m2l),y
    sta wb
    lda (m1h),y
    sbc (m2h),y
    sta wb+1
    rts
times .macro            ; a: the number for mul_y
    sta m1l
    sta m1h
    eor #$ff
    sta m2l
    sta m2h
    .endm

towards:                ; dx, dy: from us to there (signed, 4 texels) -> a: the direction. x stays
    lda #0
    sta cnt
    ldy dx
    bpl +
    lda #4
    sta cnt
    tya
    eor #$ff
    tay
    iny
+   sty wa
    ldy dy
    bpl +
    lda cnt
    ora #2
    sta cnt
    tya
    eor #$ff
    tay
    iny
+   cpy wa
    bcc _flat
    lda logs,y          ; more up or down than to the side
    ldy wa
    sec
    sbc logs,y
    jmp +
_flat:
    lda cnt
    ora #1
    sta cnt
    lda logs,y
    ldy wa
    sec
    sbc logs,y
    eor #$ff
    clc
    adc #1
+   tay
    lda atans,y
    ldy cnt
    eor _turned,y
    clc
    adc _base,y
    rts
;               right and down        right and up          left and down         left and up; then the same when more to the side
_turned .byte $ff, 0, 0, $ff, 0, $ff, $ff, 0
_base   .byte 129, 64, 0, 65, 128, 193, 1, 192

halve:                  ; wa / 2 ** y, with sign, y > 0
    lda wa+1
-   cmp #$80
    ror
    ror wa
    dey
    bne -
    sta wa+1
    rts
toward:                 ; x += (y - x) / 2 ** a. x, y: words in the zero page
    pha
    sec
    lda @w 0,y
    sbc 0,x
    sta wa
    lda @w 1,y
    sbc 1,x
    sta wa+1
    pla
    tay
    jsr halve
    ldy #wa
add_to:                 ; x += y
    clc
    lda 0,x
    adc @w 0,y
    sta 0,x
    lda 1,x
    adc @w 1,y
    sta 1,x
    rts

random:                 ; -> a. x, y stay
    lda seed
    asl
    rol seed+1
    bcc +
    eor #$2d
+   sta seed
    eor seed+1
    rts

sine    .for i = 0, i < 320, i += 1       ; without its sign, 255 = 1
    .byte <int(255.4 * abs(sin(i * 3.14159265358979 / 128)) + 0.3)
    .endfor
cosine = sine + 64
logs    .byte 0
    .for i = 1, i < 256, i += 1
    .byte <int(32 * log(i) / log(2) + 0.5)
    .endfor
atans   .for i = 0, i < 256, i += 1      ; of 2 ** (-i / 32), 256 = a full turn
    .byte <int(atan(2.0 ** (-i / 32.0)) * 128 / 3.14159265358979 + 0.5)
    .endfor
