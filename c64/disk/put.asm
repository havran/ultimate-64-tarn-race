to_drive:               ; a: a byte to the drive. CLK is high before and after it (quiet)
    sta link
    txa
    pha
    ldx #8
-   lsr link
    lda $dd00
    and #$df
    bcs +
    ora #$20
+   eor #$10
    sta $dd00           ; the bit and the edge
    jsr drive_pause
    nop
    dex
    bne -
    pla
    tax
    rts
