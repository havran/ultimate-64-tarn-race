; The things far away in every second picture (objects in things.asm): here, because the program is full

coast:                  ; the things far away move as in the last picture: a third of the work
    lda set
    eor #2
    tay
    lda s_big,y
    and #$0f
    ora big
    sta big
    ldx f_n
    dex
_next:
    stx make_n
    lda bit_of,x
    sta make_bit
    txa
    ora make_s
    sta make_x
    eor #16
    pha
    ldy f_id,x
    lda pic_no
    sta v_on,y
    lda v_y,y
    sta wa
    pla
    tay                 ; the same sprite in the last picture
    lda wa
    clc                 ; where it is now, for the next picture
    adc s_y + 8,y
    pha
    lda s_c,y
    pha
    lda s_p,y
    ldx make_x
    sta s_p,x
    sta s_p + 8,x
    tay
    lda pic_no
    sta age - FIRST_BLOCK,y
    pla
    sta s_c,x
    sta s_c + 8,x
    lda wa
    cmp #$80
    ror
    sta wb
    pla
    sta s_y + 8,x
    sec
    sbc wb
    sta s_y,x
    ldx make_n
    ldy f_id,x
    clc
    lda r_q,y
    adc v_q,y
    sta r_q,y
    clc
    lda r_y,y
    adc wa
    sta r_y,y
    sec                 ; the camera turned
    lda old_qa
    sbc qa
    sta wb
    lda old_qa+1
    sbc qa+1
    sta wb+1
    lda v_q,y
    pha
    ldy #0
    ora #0
    bpl +
    dey
+   clc
    adc wb
    sta wb
    tya
    adc wb+1
    sta wb+1
    clc
    lda wb
    adc f_xl,x
    sta wb
    sta f_xl,x
    lda wb+1
    adc f_xh,x
    sta wb+1
    sta f_xh,x
    pla
    ldx make_x
    jsr place_x
    ldx make_n
    dex
    bpl _next
    rts
