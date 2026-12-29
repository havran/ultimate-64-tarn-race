; Slipstream: who stays close behind somebody for about a second gets a short boost

behind:                 ; a step of 0. Each step looks at another one; "timer" has nothing to do in the race
    inc timer
    lda timer
    and #7
    beq _less
    tax
    ldy offset,x
    jsr aim_at
    ldx #0
    jsr bearing
    lda ahead+1         ; 16 to 56 texels in front of us,
    sec
    sbc #4
    cmp #10
    bcs _r
    lda aside+1         ; less than 8 beside our course
    clc
    adc #2
    cmp #4
    bcs _r
    lda draft
    adc #3              ; the carry is clear
    sta draft
    cmp #SLIP_FULL
    bcc _r
    lda #0
    sta draft
    lda #30
    jmp boost_on
_less:
    lda draft
    beq _r
    dec draft
_r  rts
SLIP_FULL = 14              ; 2 more in 8 steps
