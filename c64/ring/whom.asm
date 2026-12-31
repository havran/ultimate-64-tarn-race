; Before the races 2 to 4 of the cup: who must be beaten? It stands at the place of "HOLD FIRE AND STEER" (../../src/whom_to_beat.asm). The texts come from the cartridge again for each race

whom:                   ; start_panel calls it
    lda cup
    cmp #2
    bcs +
    rts
+   ldx #CRAFTS - 1     ; the best of the others
    ldy #CRAFTS - 2
-   lda points,y
    cmp points,x
    bcc +
    tya
    tax
+   dey
    bne -
    sec
    lda points
    sbc points,x
    beq _there          ; y = 0: even
    ldy #MSG_W
    bcc +
    ldy #2 * MSG_W      ; we are ahead
    bcs _there          ; always
+   eor #$ff
    adc #1              ; the carry is clear
_there:
    sta wa
    lda _at,x           ; the name
    tax
    lda #8
    sta cnt
    tya
    pha
    cpy #2 * MSG_W
    bne +
    iny
    iny
+
-   lda names_8,x
    sta _texts + 18,y
    inx
    iny
    dec cnt
    bne -
    pla
    tax
    lda wa
    beq _copy
    ldy #10
-   cmp #10
    bcc +
    sbc #10
    iny
    bcs -               ; always
+   sta _texts + 9,x
    tya
    sec
    sbc #10
    beq _copy
    sta _texts + 8,x
_copy:
    ldy #0
-   lda _texts,x
    sta panel_texts + MSG_W,y
    inx
    iny
    cpy #MSG_W
    bne -
    rts
_at     .byte range(0, 64, 8)
_texts  .text "YOU ARE EVEN WITH           "
    .text "YOU ARE    BEHIND           "
    .text "YOU ARE    AHEAD OF         "
    .cerror * - _texts != 3 * MSG_W
