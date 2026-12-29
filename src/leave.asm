; RUN/STOP and RESTORE back to the first screen of the cartridge (../tarn-race-c64/src/cart.asm). Without that cartridge it comes back and does nothing

leave:
    php
    sei
    lda $01
    pha
    lda #$37
    sta $01
    ldx #0              ; Magic Desk: bank 0, on
    stx $de00
    lda $8009           ; "TA", behind the CBM80 of the cartridge
    cmp #$54
    bne +
    lda $800a
    cmp #$41
    bne +
    jmp ($8000)         ; it puts back the 1 MHz, the colours and all else
+   pla
    sta $01
    plp
    rts
