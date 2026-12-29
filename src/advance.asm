; Lies where there is room

advance:                ; is one of the next points of "who" near? Then the one behind it is the next
    ldy #NEAR_US
    ldx who
    beq +
    ldy #NEAR_RIVAL
+   sty wa
    asl wa
    sty wb
    ldy nxt,x
    lda offset,x
    tax
    lda ahead_n
    sta cnt
_try:
    sec
    lda pos_x+2,x
    sbc way_x,y
    clc
    adc wb
    cmp wa
    bcs _no
    sec
    lda pos_y+2,x
    sbc way_y,y
    clc
    adc wb
    cmp wa
    bcc _found
_no iny
    cpy way_n
    bne +
    ldy #0
+   dec cnt
    bne _try
    rts
_found:
    iny
    cpy way_n
    bne +
    ldy #0
+   ldx who
    bne +
    stx late
+   tya
    cmp nxt,x
    sta nxt,x
    bcs +
    inc round,x
+   rts
