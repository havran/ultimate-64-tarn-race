; Lies where there is room

divide:                 ; wa / wb -> wa
    lda #0
    sta res
    sta res+1
    ldx #16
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
