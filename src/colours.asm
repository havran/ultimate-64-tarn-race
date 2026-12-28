; Lies where there is room

colours:                ; x = who -> tint_l, tint_r. x stays
    ldy #15
-   tya
    sta tint_l,y
    dey
    bpl -
    lda _orange,x
    sta tint_l + ORANGE
    lda _yellow,x
    sta tint_l + YELLOW
    lda _blue,x
    sta tint_l + BLUE
    lda shield,x        ; a shield shines
    beq +
    and #4
    beq +
    lda #AQUA
    sta tint_l + INK
    lda #WHITE
    sta tint_l + BLUE
+   ldy #15
-   lda tint_l,y
    asl
    asl
    asl
    asl
    sta tint_r,y
    dey
    bpl -
    rts
_orange .byte ORANGE, RED, TEAL, VIOLET
_yellow .byte YELLOW, ORANGE, AQUA, PINK
_blue   .byte BLUE, INK, BLUE, INK
