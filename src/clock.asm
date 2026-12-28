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
    lda #$35
    sta $01
    lda #0
    sta $dd0e
    sta $dd0f
    lda #$ff
    sta $dd04
    sta $dd05
    sta $dd06
    sta $dd07
    lda #$51
    sta $dd0f
    lda #$11
    sta $dd0e
    lda #$34
    sta $01
    rts
clock_stop:
    lda #$35
    sta $01
    lda #0
    sta $dd0e
    .for i = 0, i < 3, i += 1
    lda $dd04 + i
    eor #$ff
    sta took + i
    .endfor
    lda #$34
    sta $01
    rts

