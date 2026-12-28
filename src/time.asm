; Into the program for one and for two players: a time

time:                   ; total + x, to column y of row 1
    lda total+2,x
    and #15
    sta ROW_1,y
    lda total+1,x
    jsr _two
    sta ROW_1+2,y
    lda wa
    sta ROW_1+3,y
    lda total,x
    jsr _two
    sta ROW_1+5,y
    lda wa
    sta ROW_1+6,y
    lda #50             ; the signs, where "-" stood
    sta ROW_1+1,y
    lda #49
    sta ROW_1+4,y
    rts
_two:                   ; a -> tens in a, ones in wa
    sty wb
    ldy #$ff
    sec
-   iny
    sbc #10
    bcs -
    adc #10
    sta wa
    tya
    ldy wb
    rts

