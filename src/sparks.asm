; Sparks, dust and flames of the hovercraft

sparks:
    lda lift+1
    beq +
    rts
+   lda speed+1
    cmp #30
    bcs +
    rts
+   lda drift
    beq _dust
    jsr stage
    lda _colours,x
    ldx #10
    bne _some           ; always
_dust:                  ; snow and water fly up
    ldx surface
    beq _flames
    lda _dusts,x
    ldx #6
_some:
    sta _colour
    stx cnt
-   jsr random          ; beside the stern, left and right
    and #7
    sta wa
    lda cnt
    lsr
    lda #64
    bcc +
    lda #88
+   adc wa
    sta wa
    jsr random
    and #7              ; two lines each, in the last 9 of the picture: behind them are the pictures of the hovercraft
    clc
    adc #256 - 9
    adc one.c_lines
    sta wa+1
    lda #1
    sta bw
    lda #2
    sta bh
_colour = * + 1
    lda #0
    sta bc
    ldx wa
    lda wa+1
    jsr block
    dec cnt
    bne -
_flames:
    lda boost
    bne +
    rts
+   lda #3
    sta cnt
-   ldx cnt
    lda _f_colour,x
    sta bc
    lda _f_width,x
    sta bw
    jsr random
    and #3
    ldx cnt
    adc _f_long,x
    sta bh
    lda _f_at,x
    tax
    lda one.c_craft
    clc
    adc one.c_flame
    jsr block
    dec cnt
    bpl -
    rts
_colours .byte ICE * 17, AQUA * 17, ORANGE * 17, PINK * 17
_dusts   .byte 0, WHITE * 17, AQUA * 17
_f_colour .byte YELLOW * 17, YELLOW * 17, ORANGE * 17, ORANGE * 17
_f_width .byte 2, 2, 4, 4
_f_long  .byte 5, 5, 9, 9
_f_at    .byte 75, 83, 74, 82

