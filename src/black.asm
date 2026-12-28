; Lies where there is room

dark_line:              ; the last lines of each view, in both pictures: they stay black, nobody draws there. With one player those in the middle are drawn over
    ldx #COLUMNS - 1
_column:
    txa
    jsr page
    sta ptr+1
    lda #0
    sta ptr
    ldy #LINES_2 - DARK
_view:
    .for i = 0, i < DARK, i += 1
    lda #0
    sta (ptr),y
    iny
    .endfor
    tya
    clc
    adc #LINES_2 - DARK
    tay                 ; the carry is set behind the last view
    bcc _view
    .cerror 2 * LINES + LINES_2 - DARK < 256
    dex
    cpx #$ff
    bne _column
    rts
