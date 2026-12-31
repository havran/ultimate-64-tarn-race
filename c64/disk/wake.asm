; In front of link.asm: only who wakes the drive needs this. CLK low, until DATA is low
drive_wake:             ; the drive rests: it wakes up and sends the loader (512 bytes)
    lda $dd00
    ora #$10
    sta $dd00
-   bit $dd00
    bmi -
