; The finish: when each came over the line. For the table (table.asm)

tick:                   ; the time of the race. It stops after 21 minutes: $ff.. would be "not yet"
    lda clock+1
    cmp #$fe
    bcs _r
    inc clock
    bne _r
    inc clock+1
_r  rts

missing:                ; is one of the rivals still not at the finish? Then z is set
    ldx #CRAFTS - 1
-   ldy home_h,x
    iny
    beq _r
    dex
    bne -
    inx
_r  rts

home:                   ; rival x: has it just come over the line for the last time? x stays
    ldy home_h,x
    iny
    bne _r              ; it was there before
    lda round,x
    cmp #LAP_COUNT
    bcc _r
    clc
    lda fin_y           ; so far behind it, less 1; 4 texels
    sbc py_h,x
    cmp #20
    bcs _r
    sta wa
    lda px_h,x
    cmp fin_x2
    bcs _r
    lda wa
    lsr
    adc wa              ; so many steps ago: we ask only in each fourth step
    cmp #4
    bcc +
    lda #3
+   sta wa
    sec
    lda clock
    sbc wa
    sta home_l,x
    lda clock+1
    sbc #0
    sta home_h,x
_r  rts
