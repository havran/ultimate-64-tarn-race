steps_to_go:            ; -> a: steps of the world until the moment when this picture will be seen
    sei
    lda one.c_per
    sta due
    lda ticks
    ldx #0
    stx ticks
    cli
    cmp #8
    bcc +
    lda #8
+   rts

clock_start:            ; how long a picture takes, in microseconds
    ldx #$35
    stx $01
    lda #$11            ; from $ffff on
    sta $dd0e
    dec $01
    rts
clock_stop:
    ldx #$35
    stx $01
    lda #0
    sta $dd0e
    lda $dd04
    eor #$ff
    sta took
    lda $dd05
    eor #$ff
    sta took+1
    dec $01
    rts
