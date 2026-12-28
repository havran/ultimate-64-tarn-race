; Lies where there is room

divide_8:               ; the same when it is less than 256, twice as fast
    lda wa+1
    sta res
    lda wa
    sta wa+1
    ldx #8
    lda #0
    sta wa
    beq +               ; always
divide:                 ; wa / wb -> wa
    ldx #16
    lda #0
    sta res
+   sta res+1
-   asl wa
    rol wa+1
    rol res
    rol res+1
    lda res
    cmp wb
    tay
    lda res+1
    sbc wb+1
    bcc +
    sta res+1
    tya
    sbc wb
    sta res
    inc wa
+   dex
    bne -
    rts
