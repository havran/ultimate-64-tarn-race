; Lies where there is room

stage:                  ; -> x: 0 to 3
    ldx #0
    lda charge
    cmp #STAGE_1
    bcc +
    inx
    cmp #STAGE_2
    bcc +
    inx
    cmp #STAGE_3
    bcc +
    inx
+   rts

boost_on:               ; a: at least so many steps
    cmp boost
    bcc +
    sta boost
    lda #3
    sta sound
    lda #24
    sta sound_t
+   rts


sound_on:               ; a = which. Z is clear
    sta sound
    lda #14
    sta sound_t
    rts
