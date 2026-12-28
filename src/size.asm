; Lies where there is room

size:                   ; wb = line of the ground below the horizon -> d_step, rows, d_high (- 1), d_wide
    lda #0
    sta wb+1
    lda one.c_size
    sta wa
    lda one.c_size+1
    sta wa+1
    jsr divide
    mov d_step, wa
    lsr wa+1
    ror wa
    ldx #0
-   lda wa+1
    cmp #32
    bcs +
    ora #2 * LINES
    sta rows,x
    #add16 wa, d_step
    inx
    bne -               ; always
+   txa
    asl
    sta d_wide
    dex
    stx d_high
    rts

advance:                ; is one of the next points of "who" near? Then the one behind it is the next
    ldx who
    ldy #NEAR_US
    lda nxt,x
    cpx #0
    beq +
    ldy #NEAR_RIVAL
+   sty wa
    asl wa
    sty wb
    tay
    lda offset,x
    tax
    lda #AHEAD_N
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
    cpy #WAY_N
    bne +
    ldy #0
+   dec cnt
    bne _try
    rts
_found:
    iny
    cpy #WAY_N
    bne +
    ldy #0
+   ldx who
    tya
    cmp nxt,x
    sta nxt,x
    bcs +
    inc round,x
+   rts
