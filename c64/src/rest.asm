; When fire asks for the table before all are at the finish (results)

rest:                   ; the race goes on, unseen, until all are at the finish; 40 seconds of the race at most
    .if TURNING && !RING
    inc $01
    jsr silence
    dec $01
    .else
    jsr silence
    .endif
    lda clock+1
    clc
    adc #8
    sta timer
_step:
    jsr missing
    bne _r
    lda clock+1
    cmp timer
    bcs _r
    jsr tick
    inc parity
    jsr items
    jsr shots
    jsr rivals
    .if TURNING
    lda #1
    sta ran
    jsr moves
    .endif
    jmp _step
_r  rts
