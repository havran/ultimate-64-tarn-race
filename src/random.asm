
random:                 ; -> a. x, y stay
    lda seed
    asl
    rol seed+1
    bcc +
    eor #$2d
+   sta seed
    eor seed+1
    rts

sound_on:               ; a = which. Z is clear
    sta sound
    lda #14
    sta sound_t
    rts
