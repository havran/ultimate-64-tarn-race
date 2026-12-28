; Boxes, mines and shots in the picture: two rectangles each

thing:                  ; wb = line of the ground, d_left = its middle, who
    lda d_left+1
    cmp #2
    bcs _r1
    lsr
    lda d_left
    ror
    cmp #COLUMNS
    bcc +
_r1 rts
+   sta d_left
    ldy #0              ; box, mine, shot
    lda who
    cmp #ACTORS + BOXES
    bcc +
    iny
+   cmp #ACTORS
    bcs +
    ldy #2
+   lda wb
    lsr
    lsr
    lsr
    cpy #0
    beq +
    lsr
+   cmp #1              ; far away: never 0
    bcs +
    lda #1
+   sta d_wide          ; columns
    cpy #1
    beq +
    asl                 ; a mine is flat
+   sta d_high
    lda wb
    sec
    sbc one.c_horizon
    sec
    sbc d_high
    sta d_top
    lda d_wide
    lsr
    eor #$ff
    sec
    adc d_left
    sta d_left
    lda _outer,y
    jsr _rect
    lda d_wide          ; the inner one: half as big
    lsr
    beq _r
    sta d_wide
    lsr
    clc
    adc d_left
    sta d_left
    lsr d_high
    lda d_high
    lsr
    clc
    adc d_top
    sta d_top
    lda _inner,y
    cpy #1
    bne _rect
    lda frames          ; a mine blinks
    and #8
    beq _rect
    lda #RED * 17
_rect:                  ; d_left, d_top can be a little below 0. y stays
    sta bc
    sty d_flip
    lda d_wide
    sta bw
    lda d_high
    sta bh
    ldx d_left
    cpx #200
    bcc +
    txa
    clc
    adc bw
    sta bw
    bcc _out
    beq _out
    ldx #0
+   txa
    clc
    adc bw
    cmp #COLUMNS + 1
    bcc +
    txa
    eor #$ff
    sec
    adc #COLUMNS
    sta bw
+   lda d_top
    cmp #200
    bcc +
    adc bh              ; and the carry: one line does not matter
    bcc _out
    beq _out
    sta bh
    lda #0
+   sta wa
    cmp one.c_lines
    bcs _out
    adc bh
    cmp one.c_lines
    bcc +
    beq +
    lda one.c_lines
    sbc wa
    sta bh
+   lda wa
    jsr block
_out:
    ldy d_flip
_r  rts
_outer .byte YELLOW * 17, INK * 17, RED * 17
_inner .byte PINK * 17, WHITE * 17, YELLOW * 17
