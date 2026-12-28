; Lies where there is room

colours:                ; x = who -> tint_l, tint_r. x stays
    ldy #15
-   tya
    sta tint_l,y
    dey
    bpl -
    txa                 ; whose colours: the second player has those of the second rival
    cpx #2
    bcs +
    eor flip
+   tay
    beq +
    cpy #3
    bcs +
colours_two:
    ldy split           ; result.asm changes this
    beq _one
    eor #3
_one:
    tay
+   lda _orange,y
    sta tint_l + ORANGE
    lda _yellow,y
    sta tint_l + YELLOW
    lda _blue,y
    sta tint_l + BLUE
    lda _red,y
    sta tint_l + RED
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
_orange .byte ORANGE, RED, TEAL, VIOLET, YELLOW, INK, PINK, ICE2
_yellow .byte YELLOW, ORANGE, AQUA, PINK, WHITE, ROAD2, WHITE, WHITE
_blue   .byte BLUE, INK, BLUE, INK, INK, RED, VIOLET, BLUE
_red    .byte RED, INK, BLUE, INK, ORANGE, INK, VIOLET, BLUE
